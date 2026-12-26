package com.sidgame.memory_maze

import android.opengl.*
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.Surface
import android.content.res.AssetManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.util.concurrent.atomic.AtomicReference

class MainActivity : FlutterActivity() {
    private var archiveAudio: ArchiveAudio? = null
    private var worker: TempleRenderThread? = null
    private var channel: MethodChannel? = null
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        archiveAudio = ArchiveAudio(this, flutterEngine.dartExecutor.binaryMessenger)
        val main = Handler(Looper.getMainLooper())
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sidgame/renderer")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            val args = call.arguments as? Map<*, *> ?: emptyMap<Any,Any>()
            fun size(key: String) = ((args[key] as? Number)?.toInt() ?: 720).coerceIn(32,4096)
            when(call.method) {
                "initialize" -> {
                    worker?.close()
                    val entry = flutterEngine.renderer.createSurfaceTexture()
                    val thread = TempleRenderThread(assets, entry, size("width"), size("height"),
                        { error ->
                            main.post {
                                if (error == null) result.success(entry.id())
                                else result.error("native_graphics", error, null)
                            }
                        }, { message -> main.post { ch.invokeMethod("rendererError",message) } },
                        { main.post { entry.release() } })
                    worker = thread
                    thread.start()
                }
                "resize" -> {worker?.resize(size("width"),size("height")); result.success(null)}
                "update" -> { val f = (args["frame"] as? Map<*, *>) ?: args; worker?.update(f); result.success(null)}
                "dispose" -> {worker?.close();worker=null; result.success(null)}
                else -> result.notImplemented()
            }
        }
    }
    override fun onPause(){archiveAudio?.foreground(false);worker?.suspended=true;super.onPause()}
    override fun onResume(){super.onResume();archiveAudio?.foreground(true);worker?.suspended=false}
    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        archiveAudio?.close(); archiveAudio=null
        channel?.setMethodCallHandler(null); channel=null; worker?.close();worker=null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

private class TempleRenderThread(
    private val assets:AssetManager,private val entry:TextureRegistry.SurfaceTextureEntry,
    w:Int,h:Int,private val ready:(String?)->Unit,private val broken:(String)->Unit,private val released:()->Unit
):Thread("MemoryMaze-GLES") {
    private val frame = AtomicReference<Map<*,*>>(emptyMap<Any?,Any?>())
    fun update(incoming:Map<*,*>){
        // Latest-frame mailbox retains the static graph even if an incremental frame arrives before the GL thread polls.
        val previous=frame.get()
        val merged=HashMap<Any?,Any?>()
        for(k in listOf("cells","level","path")) if(previous.containsKey(k))merged[k]=previous[k]
        merged.putAll(incoming);frame.set(merged)
    }
    @Volatile private var alive=true
    @Volatile var suspended=false
    private val dimensions=AtomicReference(Pair(w,h))
    fun close(){alive=false;interrupt()}
    fun resize(w:Int,h:Int){dimensions.set(Pair(w,h))}
    override fun run(){
        var d=EGL14.EGL_NO_DISPLAY;var s=EGL14.EGL_NO_SURFACE;var c=EGL14.EGL_NO_CONTEXT
        var nativeSurface:Surface?=null;var scene:TempleScene?=null;var announced=false
        try{
            d=EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY);check(d!=EGL14.EGL_NO_DISPLAY)
            val major=IntArray(1);val minor=IntArray(1);check(EGL14.eglInitialize(d,major,0,minor,0)){"EGL display unavailable"}
            fun applySize(pair:Pair<Int,Int>):Pair<Int,Int>{
                val factor=minOf(1.0, 1440.0/maxOf(pair.first,pair.second), kotlin.math.sqrt(1650000.0/(pair.first.toDouble()*pair.second)))
                val a=(pair.first*factor).toInt().coerceAtLeast(32);val b=(pair.second*factor).toInt().coerceAtLeast(32)
                entry.surfaceTexture().setDefaultBufferSize(a,b);return Pair(a,b)
            }
            var requested=dimensions.get();var actual=applySize(requested)
            nativeSurface=Surface(entry.surfaceTexture())
            // Prefer 4x multisampling for clean silhouettes and masonry at mobile resolution;
            // some Android EGL/SurfaceTexture drivers reject multisampled windows, so actually
            // attempt context + window + make-current before falling to 2x or the old safe setup.
            for(samples in listOf(4,2,0)){
                val options=intArrayOf(EGL14.EGL_SURFACE_TYPE,EGL14.EGL_WINDOW_BIT,EGL14.EGL_RENDERABLE_TYPE,0x40,
                    EGL14.EGL_RED_SIZE,8,EGL14.EGL_GREEN_SIZE,8,EGL14.EGL_BLUE_SIZE,8,EGL14.EGL_ALPHA_SIZE,8,
                    EGL14.EGL_DEPTH_SIZE,if(samples>0)24 else 16,
                    EGL14.EGL_SAMPLE_BUFFERS,if(samples>0)1 else 0,EGL14.EGL_SAMPLES,samples,EGL14.EGL_NONE)
                val configs=arrayOfNulls<EGLConfig>(1);val n=IntArray(1)
                if(!EGL14.eglChooseConfig(d,options,0,configs,0,1,n,0)||n[0]==0)continue
                val candidate=EGL14.eglCreateContext(d,configs[0],EGL14.EGL_NO_CONTEXT,intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION,3,EGL14.EGL_NONE),0)
                if(candidate==EGL14.EGL_NO_CONTEXT)continue
                val window=EGL14.eglCreateWindowSurface(d,configs[0],nativeSurface,intArrayOf(EGL14.EGL_NONE),0)
                if(window!=EGL14.EGL_NO_SURFACE && EGL14.eglMakeCurrent(d,window,window,candidate)){
                    c=candidate;s=window;break
                }
                if(window!=EGL14.EGL_NO_SURFACE)EGL14.eglDestroySurface(d,window)
                EGL14.eglDestroyContext(d,candidate)
            }
            check(c!=EGL14.EGL_NO_CONTEXT && s!=EGL14.EGL_NO_SURFACE){ "Unable to start an OpenGL ES 3 texture window" }
            EGL14.eglSwapInterval(d,1)
            scene=TempleScene(assets)
            ready(null);announced=true
            var last=System.nanoTime();var t=0f
            while(alive){
                val tick=System.nanoTime()
                if(suspended){SystemClock.sleep(75);last=System.nanoTime();continue}
                if(dimensions.get()!=requested){requested=dimensions.get();actual=applySize(requested)}
                val f=frame.get()
                // Flutter draws opaque cinematic art on these screens. Keep the
                // initialized EGL context and static graph, not an invisible
                // full-resolution shadow/scene pass at 60 fps. Empty is the
                // brief interval between initialize() and the first state.
                if(f.isEmpty() || f["phase"]=="intro" || f["phase"]=="lobby"){
                    SystemClock.sleep(24);last=System.nanoTime();continue
                }
                val dt=((tick-last)/1e9f).coerceIn(0f,.075f);last=tick
                if(f["paused"]!=true)t+=dt
                scene.draw(f,actual.first,actual.second,t,dt)
                if(!EGL14.eglSwapBuffers(d,s) && alive) error("Android graphics surface lost (${EGL14.eglGetError()})")
                val idle=f["paused"]==true
                val sleep=(if(idle) 65000000L else 16666667L)-(System.nanoTime()-tick)
                if(sleep>0)SystemClock.sleep(sleep/1000000L)
            }
        }catch(e:Throwable){
            val msg=e.message?:e.javaClass.simpleName
            if(alive){Log.e("MemoryMaze","Native renderer",e);if(announced)broken(msg) else ready(msg)}
            else if(!announced) ready("Renderer disposed")
        }finally{
            try{scene?.close()}catch(_:Throwable){}
            if(d!=EGL14.EGL_NO_DISPLAY){
                EGL14.eglMakeCurrent(d,EGL14.EGL_NO_SURFACE,EGL14.EGL_NO_SURFACE,EGL14.EGL_NO_CONTEXT)
                if(s!=EGL14.EGL_NO_SURFACE)EGL14.eglDestroySurface(d,s)
                if(c!=EGL14.EGL_NO_CONTEXT)EGL14.eglDestroyContext(d,c)
                EGL14.eglReleaseThread()
                // Flutter shares the process DEFAULT_DISPLAY. Its lifetime is owned by the engine.
            }
            nativeSurface?.release();released()
        }
    }
}
