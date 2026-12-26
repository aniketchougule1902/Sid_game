package com.sidgame.memory_maze

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.math.cos
import kotlin.math.sin
import kotlin.random.Random

/** One native local-media mixer; no permission, network, decoder plugin or Flutter texture needed. */
internal class ArchiveAudio(private val ctx: Context, messenger: BinaryMessenger) {
    private val handler = Handler(Looper.getMainLooper())
    private val audioManager = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val attrs = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
    private val port = MethodChannel(messenger,"sidgame/audio")
    private val fx = SoundPool.Builder().setMaxStreams(7).setAudioAttributes(
        AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build()
    private val tracks = mapOf(
        "intro" to R.raw.archive_intro, "lobby" to R.raw.archive_lobby, "preview" to R.raw.archive_preview,
        "play" to R.raw.archive_play, "win" to R.raw.archive_win, "loss" to R.raw.archive_loss, "finale" to R.raw.archive_finale)
    private val effects = mapOf(
        "tap" to R.raw.fx_tap,"step" to R.raw.fx_step,"gate" to R.raw.fx_gate,"fracture" to R.raw.fx_fracture,
        "checkpoint" to R.raw.fx_checkpoint,"reveal" to R.raw.fx_reveal)
    private val sounds = mutableMapOf<String,Int>()
    private val loaded = mutableSetOf<Int>()
    private val activeStreams = ArrayDeque<Int>()
    private val lastTrigger = mutableMapOf<String,Long>()
    private data class Stem(val name:String, val player:MediaPlayer, var gain:Float=0f, var ended:Boolean=false)
    private var now:Stem? = null
    private var tail:Stem? = null
    private var pending:Stem? = null
    private var previousGain=1f
    private var fadeStart=0L
    private var wanted=""
    private var pausedScene=false
    private var visible=false
    private var granted=false
    private var interrupted=false
    private var dead=false
    private var duck=1f
    private var music=.77f
    private var sfx=.83f

    private val focusListener=AudioManager.OnAudioFocusChangeListener { change ->
        handler.post { if (!dead) when(change) {
            AudioManager.AUDIOFOCUS_GAIN -> {
                granted=true; interrupted=false; duck=1f; if(visible) reconcile()
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> { duck=.20f; volumes() }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT, AudioManager.AUDIOFOCUS_LOSS -> {
                granted=false; interrupted=true; hush()
            }
        } }
    }
    private val request=if(Build.VERSION.SDK_INT>=26)
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN).setAudioAttributes(attrs)
            .setOnAudioFocusChangeListener(focusListener,handler).build() else null

    init {
        fx.setOnLoadCompleteListener { _,id,status -> if(!dead && status==0) loaded.add(id) }
        for((n,id) in effects) sounds[n]=fx.load(ctx,id,1)
        port.setMethodCallHandler { call,result ->
            if (dead) { result.success(null); return@setMethodCallHandler }
            when(call.method) {
                "scene" -> setScene(call.argument<String>("name") ?: "")
                "cue" -> playFx(call.argument<String>("name") ?: "")
                "mix" -> {
                    music=(call.argument<Number>("music")?.toFloat()?:music).coerceIn(0f,1f)
                    sfx=(call.argument<Number>("effects")?.toFloat()?:sfx).coerceIn(0f,1f)
                    if(music==0f && sfx==0f) { hush(); yieldFocus() } else {
                        if(music==0f) { dispose(now); dispose(tail); dispose(pending); now=null; tail=null; pending=null }
                        if(sfx==0f) stopFx()
                        reconcile()
                    }
                }
                else -> { result.notImplemented(); return@setMethodCallHandler }
            }
            result.success(null)
        }
    }
    private fun setScene(name:String) {
        val next=if(name=="pause") wanted else name
        if(next !in tracks) return
        pausedScene=name=="pause"
        wanted=next
        reconcile()
    }
    @Suppress("DEPRECATION")
    private fun focus():Boolean {
        if(granted) return true
        if(!visible || interrupted || dead || (music==0f && sfx==0f)) return false
        val status=if(Build.VERSION.SDK_INT>=26 && request!=null) audioManager.requestAudioFocus(request)
        else audioManager.requestAudioFocus(focusListener,AudioManager.STREAM_MUSIC,AudioManager.AUDIOFOCUS_GAIN)
        granted=status==AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        return granted
    }
    @Suppress("DEPRECATION")
    private fun yieldFocus(){
        if(!granted && !interrupted)return
        granted=false; interrupted=false; duck=1f
        if(Build.VERSION.SDK_INT>=26 && request!=null) audioManager.abandonAudioFocusRequest(request)
        else audioManager.abandonAudioFocus(focusListener)
    }
    fun foreground(value:Boolean) {
        if(dead)return
        visible=value
        if(!value){hush();yieldFocus()} else {interrupted=false; reconcile()}
    }
    private fun queue(name:String) {
        val id=tracks[name]?:return
        val player=MediaPlayer()
        val stem=Stem(name,player)
        pending=stem
        try {
            player.setAudioAttributes(attrs)
            ctx.resources.openRawResourceFd(id).use{
                player.setDataSource(it.fileDescriptor,it.startOffset,it.length)
            }
            player.setOnCompletionListener {stem.ended=true}
            player.setOnErrorListener {_,_,_->
                stem.ended=true
                if(pending===stem){pending=null;dispose(stem)}
                true
            }
            player.setOnPreparedListener {
                if(dead || pending!==stem || stem.name!=wanted || music==0f){
                    if(pending===stem)pending=null
                    dispose(stem)
                }else{
                    pending=null
                    player.isLooping=name=="lobby"||name=="preview"||name=="play"
                    player.setVolume(0f,0f)
                    dispose(tail);tail=now;previousGain=tail?.gain?:0f
                    now=stem;fadeStart=SystemClock.elapsedRealtime()
                    if(visible&&granted){start(tail);start(stem);handler.removeCallbacks(blend);blend.run()}
                }
            }
            // Decode/prepare on the native media thread, not on Flutter's input path.
            player.prepareAsync()
        }catch(_:Exception){if(pending===stem)pending=null;dispose(stem)}
    }
    private fun reconcile() {
        if(!visible || wanted.isEmpty() || music==0f || !focus()) {volumes();return}
        if(pending!=null && pending?.name!=wanted){dispose(pending);pending=null}
        if(now?.name!=wanted && pending?.name!=wanted) queue(wanted)
        start(tail);start(now)
        handler.removeCallbacks(blend);blend.run()
    }
    private fun start(s:Stem?) { if(s!=null && !s.ended)runCatching {if(!s.player.isPlaying)s.player.start()} }
    private val blend = object:Runnable {
        override fun run(){
            if(dead||!visible||!granted)return
            val t=((SystemClock.elapsedRealtime()-fadeStart)/720.0).coerceIn(0.0,1.0)
            now?.gain=sin(t*Math.PI*.5).toFloat()
            tail?.gain=previousGain*cos(t*Math.PI*.5).toFloat()
            volumes()
            if(t<1.0)handler.postDelayed(this,24L) else {dispose(tail);tail=null}
        }
    }
    private fun volumes(){
        for(s in listOfNotNull(now,tail)){
            val v=s.gain*music*duck*(if(pausedScene) .32f else 1f)
            runCatching { s.player.setVolume(v,v) }
        }
    }
    private fun playFx(n:String){
        if(!visible||!granted && !focus() || sfx==0f||dead) return
        val id=sounds[n]?:return
        if(id !in loaded) return
        val t=SystemClock.elapsedRealtime()
        if(t-(lastTrigger[n]?:-1000L) < when(n){"step"->295L;"tap"->75L;else->160L}) return
        lastTrigger[n]=t
        val vol=(when(n){"step"->.46f;"tap"->.51f;"fracture"->.78f;else->.86f})*sfx*duck
        val lr=if(n=="step") Random.nextFloat()*.22f-.11f else 0f
        val rate=if(n=="step") .92f+Random.nextFloat()*.14f else 1f
        val stream=fx.play(id,vol*(1f-lr.coerceAtLeast(0f)),vol*(1f+lr.coerceAtMost(0f)),1,0,rate)
        if(stream!=0){ activeStreams.addLast(stream); if(activeStreams.size>16)activeStreams.removeFirst() }
    }
    private fun stopFx(){while(activeStreams.isNotEmpty()) fx.stop(activeStreams.removeFirst())}
    private fun hush(){
        handler.removeCallbacks(blend)
        for(s in listOfNotNull(now,tail))runCatching { if(s.player.isPlaying)s.player.pause() }
        stopFx()
    }
    private fun dispose(s:Stem?) { if(s!=null)runCatching{s.player.setOnPreparedListener(null);s.player.setOnErrorListener(null);s.player.setOnCompletionListener(null);s.player.release()} }
    fun close(){
        if(dead)return
        dead=true;port.setMethodCallHandler(null);hush();yieldFocus()
        dispose(now);dispose(tail);dispose(pending); now=null;tail=null;pending=null
        fx.setOnLoadCompleteListener(null);fx.release()
        handler.removeCallbacksAndMessages(null)
    }
}
