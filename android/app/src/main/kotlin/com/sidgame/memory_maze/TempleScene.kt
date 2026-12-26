package com.sidgame.memory_maze

import android.content.res.AssetManager
import android.opengl.GLES30.*
import android.opengl.Matrix
import kotlin.math.*

private fun unitM():FloatArray=FloatArray(16).also{Matrix.setIdentityM(it,0)}
private fun transform(x:Float,y:Float,z:Float,yaw:Float=0f,scale:Float=1f):FloatArray=unitM().also{
    Matrix.translateM(it,0,x,y,z);Matrix.rotateM(it,0,yaw,0f,1f,0f);Matrix.scaleM(it,0,scale,scale,scale)}
private data class GatePose(val mat:FloatArray,val dir:Int,val x:Float,val z:Float)
internal class TempleScene(assets:AssetManager){
    private val sky=Program(SKY_V,SKY_F);private val world=Program(WORLD_V,WORLD_F);private val depth=Program(DEPTH_V,DEPTH_F)
    private val glow=Program(GLOW_V,GLOW_F);private var motes:Motes?=null
    private val maps=Maps(assets);private val shadow=Shadow()
    // Preserve the original Ori asset as a playable fallback if the detailed expedition rig cannot be loaded.
    private val original=try { Glb(assets,"Realistic-Explorer.glb",true) }
        catch(e:Exception){ android.util.Log.w("MemoryMaze","Detailed explorer unavailable; using original keeper",e); Glb(assets,"Ori-Wick-Keeper.glb",true) }
    private val gate=Batch(Glb(assets,"Astral-Gate.glb",false).staticData())
    private var blocks:Batch?=null;private var backdrop:Batch?=null;private val gatePoses=ArrayList<GatePose>()
    private var staticCells:Any?=null;private var rooms:Map<Int,Room> = emptyMap();private var path:List<Int> = emptyList()
    private var geomKey="";private var backdropKey="";private var previousPhase=""
    private val vp=FloatArray(16);private val inv=FloatArray(16);private val lightVP=FloatArray(16);private val id=unitM()
    private val proj=FloatArray(16);private val view=FloatArray(16)
    private var target=V(0f,0f,0f);private var eye=V(0f,5f,12f)
    private var heroX=0f;private var heroZ=0f;private var heading=0f;private var walkClock=0f
    private val skyColors=arrayOf(V(.25f,.39f,.40f),V(.23f,.225f,.37f),V(.49f,.315f,.23f))
    private val sunColors=arrayOf(V(2.15f,1.81f,1.42f),V(1.75f,1.45f,2.1f),V(2.23f,1.73f,1.25f))
    private var cinematic=false;private var overview=false;private var realm=0;private var t=0f
    private var skyModel=id
    fun draw(f:Map<*,*>,w:Int,h:Int,time:Float,dt:Float){
        val phase=f["phase"] as? String?:"intro"
        cinematic=phase=="intro"||phase=="lobby";overview=phase=="preview"
        realm=f.int("realm").coerceIn(0,2)
        val reduced=f["reducedMotion"]==true;t=if(reduced)0f else time
        val cells=f["cells"]
        if(cells is List<*> && cells!==staticCells){
            staticCells=cells;rooms=roots(cells);geomKey=""
            path=(f["path"] as? List<*>)?.mapNotNull{(it as? Number)?.toInt()}?:emptyList()
        }
        val level=f["level"] as? Map<*,*>;val seed=level?.int("seed")?:1
        val c=rooms[f.int("currentId")];val travel=f["travel"] as? Map<*,*>
        val hero=f["hero"] as? Map<*,*>
        val hx=if(cinematic)0f else hero?.num("x",c?.x?:0f)?:c?.x?:0f
        val hz=if(cinematic)1.45f else hero?.num("z",c?.z?:0f)?:c?.z?:0f
        val ang=if(cinematic) .40f else hero?.num("heading")?:0f
        val phaseJump=phase!=previousPhase || previousPhase.isEmpty()
        if(phaseJump || abs(heroX-hx)+abs(heroZ-hz)>19f){heroX=hx;heroZ=hz;heading=ang}
        else {
            // Platform messages are coalesced at 30 Hz. Interpolate rather than rendering 30 Hz position jumps.
            val a=1-exp(-dt*36);heroX+=(hx-heroX)*a;heroZ+=(hz-heroZ)*a
            heading+=atan2(sin(ang-heading),cos(ang-heading))*(1-exp(-dt*20))
        }
        val isWrong=travel?.get("kind")=="wrong";val progress=travel?.num("progress")?:0f
        // For a missed turn, reveal only already traversed bridge segments directly under or near the actor.
        val recall=if(isWrong)path.take((f.int("step")+1).coerceIn(0,path.size)).filter{key->
            val r=rooms[key];r!=null && abs(r.x-hx)+abs(r.z-hz)<=16.5f
        }else emptyList()
        val gateVisible=if(travel!=null && !isWrong && progress>.28f)1 else 0
        val key="$phase:$realm:$seed:${c?.id}:${travel?.int("fromId")}:${travel?.int("toId")}:$gateVisible:$isWrong:$recall"
        if(geomKey!=key){
            val b=MeshBuilder();gatePoses.clear();val ar=Architect(realm,seed)
            val dust=ArrayList<Float>()
            fun mote(x:Float,y:Float,z:Float,color:V,size:Float,alpha:Float,type:Float){
                dust.addAll(listOf(x,y,z,color.x,color.y,color.z,size,alpha,type))
            }
            fun lightRoom(r:Room){
                for(sign in intArrayOf(-1,1))mote(r.x+sign*3.82f,2.22f,r.z+sign*3.82f,V(1f,.54f,.18f),2.15f,.42f,0f)
                val rand=kotlin.random.Random(seed+r.id*251)
                val tint=when(realm){0->V(.71f,1f,.71f);1->V(.75f,.61f,1f);else->V(1f,.72f,.32f)}
                repeat(20){mote(r.x+(rand.nextFloat()-.5f)*10f,.6f+rand.nextFloat()*3.45f,r.z+(rand.nextFloat()-.5f)*10f,tint,.047f+rand.nextFloat()*.07f,.31f+rand.nextFloat()*.3f,1f)}
            }
            fun addGate(r:Room,d:Int){
                val x=r.x+DX[d]*4.04f;val z=r.z+DZ[d]*4.04f
                val m=transform(x,.06f,z,-d*90f)
                gatePoses.add(GatePose(m,d,x,z));ar.gateRune(b,r,d)
            }
            if(cinematic){
                val r=Room(-1,0,0,-1,emptyMap());ar.room(b,r,setOf(0),true);lightRoom(r);addGate(r,0);ar.bridge(b,r,0,true,true)
                val far=Room(-2,0,-1,-1,emptyMap());ar.room(b,far,setOf(2,0),true);lightRoom(far);addGate(far,0)
            }else if(overview){
                for(r in rooms.values){
                    val dirs=r.doors.keys.toMutableSet()
                    rooms[r.parent]?.let{other->index(r,other)?.let(dirs::add)}
                    ar.room(b,r,dirs,false,r.id==f.int("startId"),r.id==f.int("endId"))
                    for(d in r.doors.keys)ar.bridge(b,r,d,true,false)
                }
            }else if(c!=null){
                ar.room(b,c,c.doors.keys,true);lightRoom(c)
                for(d in c.doors.keys){addGate(c,d);if(travel?.int("dir")!=d)ar.bridge(b,c,d,false,true,true)}
                if(travel!=null){
                    val origin=rooms[travel.int("fromId")]?:c;val dest=rooms[travel.int("toId")]
                    val dir=travel.int("dir").coerceIn(0,3);ar.bridge(b,origin,dir,!isWrong,true)
                    if(!isWrong && gateVisible==1 && dest!=null){
                        val back=(dir+2)%4;ar.room(b,dest,setOf(back),true);lightRoom(dest);addGate(dest,back)
                    }else if(isWrong){
                        // Mystic seal appears at the dead-end lip, not the remote branch.
                        val ex=origin.x+DX[dir]*8.0f;val ez=origin.z+DZ[dir]*8.0f
                        b.shaft(ex,.04f,ez,.55f,.31f,.55f,ar.rock,6);b.shaft(ex,.59f,ez,.29f,.02f,.67f,Pig(1f,.24f,.095f,7),6)
                        val prior=path.take((f.int("step")+1).coerceIn(0,path.size))
                        for(j in 0 until prior.size-1){
                            val a=rooms[prior[j]]?:continue;val destPrev=rooms[prior[j+1]]?:continue
                            if(a.id !in recall && destPrev.id !in recall)continue;val d=index(a,destPrev)?:continue
                            ar.bridge(b,a,d,true,true)
                            if(a.id in recall && a.id!=c.id){
                                val dirs=mutableSetOf(d)
                                if(j>0)rooms[prior[j-1]]?.let{index(a,it)?.let(dirs::add)}
                                ar.room(b,a,dirs,true)
                            }
                        }
                    }
                }
            }
            motes?.close();motes=if(dust.isEmpty())null else Motes(dust.toFloatArray());blocks?.close();blocks=Batch(b.vertices());geomKey=key
        }
        val bgKey="$realm:$cinematic";if(backdropKey!=bgKey){
            val b=MeshBuilder();Architect(realm,1).skyline(b,cinematic);backdrop?.close();backdrop=Batch(b.vertices());backdropKey=bgKey
        }
        if(!overview && f["paused"]!=true){walkClock+=dt*(if(hero?.get("walking")==true && !cinematic)1.18f else .85f)}
        // Ori faces +Z in the original asset; controller heading zero points north (-Z).
        val model=transform(heroX,.07f,heroZ,if(cinematic)22f+sin(t*.22f)*2.5f else 180f-heading*57.29578f,if(cinematic)1.36f else 1.15f)
        original.animate(model,if(hero?.get("walking")==true && !cinematic)"Walk" else "Idle",walkClock)
        val aspect=w.toFloat()/maxOf(1,h);val pov=if(overview)39f else if(cinematic)42f else 47f
        var desiredTarget:V;var desiredEye:V
        if(overview && rooms.isNotEmpty()){
            val minX=rooms.values.minOf{it.x};val maxX=rooms.values.maxOf{it.x};val minZ=rooms.values.minOf{it.z};val maxZ=rooms.values.maxOf{it.z}
            val cx=(minX+maxX)/2;val cz=(minZ+maxZ)/2
            // Fit full connected graph in both orientations. Screen center remains under the overlay's protected center.
            val halfTan=tan(pov*.0087266463f)
            val height=max((maxX-minX+13.5f)/(2*halfTan*aspect*.90f),(maxZ-minZ+14f)/(2*halfTan*.70f))
            desiredTarget=V(cx,0f,cz);desiredEye=V(cx,height,cz+height*.045f)
        }else if(cinematic){
            val a=if(reduced).34f else .36f+.16f*sin(t*.13f)
            val dist=if(aspect<.8f)9.5f else 8.4f
            desiredEye=V(sin(a)*dist,2.95f+.22f*cos(t*.16f),cos(a)*dist+1.8f)
            desiredTarget=V(-.36f,2.04f,-.70f)
        }else{
            val portrait=aspect<.85f;val back=if(portrait)11.55f else 8.15f
            val up=if(portrait)10.9f else 8.95f
            val fit=max(1f,.80f/aspect)
            desiredTarget=V(heroX, .55f,heroZ-.68f)
            desiredEye=V(heroX+.68f,up*fit,heroZ+back*fit)
        }
        if(phaseJump && (overview || previousPhase=="preview" || cinematic || previousPhase.isEmpty())){
            // Never ease through an entire secret map when exiting preview.
            target=desiredTarget;eye=desiredEye
        }else{
            val a=1-exp(-dt*(if(reduced)30f else 8.5f));target=target+(desiredTarget-target)*a;eye=eye+(desiredEye-eye)*a
        }
        previousPhase=phase
        Matrix.setLookAtM(view,0,eye.x,eye.y,eye.z,target.x,target.y,target.z,0f,1f,0f)
        Matrix.perspectiveM(proj,0,pov,aspect,.13f,max(365f, eye.y+185f));Matrix.multiplyMM(vp,0,proj,0,view,0);Matrix.invertM(inv,0,vp,0)
        val shTarget=if(cinematic)V(0f,1f,-2.5f) else V(heroX,.4f,heroZ)
        Matrix.setLookAtM(view,0,shTarget.x-18f,shTarget.y+36f,shTarget.z-9f,shTarget.x,shTarget.y,shTarget.z,0f,1f,0f)
        Matrix.orthoM(proj,0,-17f,17f,-17f,17f,2f,80f);Matrix.multiplyMM(lightVP,0,proj,0,view,0)
        skyModel=if(cinematic)id else transform(heroX,0f,heroZ)
        if(!overview){
            glBindFramebuffer(GL_FRAMEBUFFER,shadow.fb[0]);glViewport(0,0,shadow.size,shadow.size);glEnable(GL_DEPTH_TEST);glDepthMask(true)
            glClear(GL_DEPTH_BUFFER_BIT);depth.use();depth.mat("uVP",lightVP)
            glEnable(GL_POLYGON_OFFSET_FILL);glPolygonOffset(1.5f,2.5f);drawModels(depth,true);glDisable(GL_POLYGON_OFFSET_FILL)
        }
        glBindFramebuffer(GL_FRAMEBUFFER,0);glViewport(0,0,w,h);glDepthMask(true);glClear(GL_DEPTH_BUFFER_BIT or GL_COLOR_BUFFER_BIT)
        glDisable(GL_DEPTH_TEST);glDepthMask(false);sky.use();sky.mat("uInv",inv);sky.vec("uEye",eye)
        sky.vec("uSky",skyColors[realm]);sky.vec("uSun",sunColors[realm]);glUniform1f(sky.u("uTime"),t);glUniform1f(sky.u("uOverview"),if(overview)1f else 0f);glDrawArrays(GL_TRIANGLES,0,3)
        glDepthMask(true);glEnable(GL_DEPTH_TEST);world.use();world.mat("uVP",vp);world.mat("uShadowVP",lightVP)
        maps.bind();glActiveTexture(GL_TEXTURE3);glBindTexture(GL_TEXTURE_2D,shadow.depth[0])
        for((i,s) in listOf("uAlbedo","uNormal","uRough","uShadow").withIndex())glUniform1i(world.u(s),i)
        world.vec("uEye",eye);world.vec("uSky",skyColors[realm]);world.vec("uSun",sunColors[realm]);world.vec("uHero",V(heroX,0f,heroZ))
        glUniform1f(world.u("uTime"),t);glUniform1f(world.u("uOverview"),if(overview)1f else 0f)
        drawModels(world,false)
        if(!overview && motes!=null){
            glow.use();glow.mat("uVP",vp);glUniform1f(glow.u("uTime"),t);glUniform1f(glow.u("uHeight"),h.toFloat())
            glEnable(GL_BLEND);glBlendFunc(GL_ONE,GL_ONE);glDepthMask(false);motes?.draw();glDepthMask(true);glDisable(GL_BLEND)
        }
    }
    private fun drawModels(p:Program,onlyShadows:Boolean){
        if(!onlyShadows && !overview){p.mat("uModel",skyModel);backdrop?.render()}
        p.mat("uModel",id);blocks?.render()
        for(g in gatePoses){
            // A near camera-facing arch is cut away to expose the hero and touch controls.
            // Its compass threshold remains on the floor so the direction stays readable.
            if(!cinematic && !overview && g.z>heroZ+1.12f && abs(g.x-heroX)<2.65f && g.dir==2)continue
            p.mat("uModel",g.mat);gate.render()
        }
        if(!overview)original.render{model,batch->p.mat("uModel",model);batch.render()}
    }
    private fun index(a:Room,b:Room):Int?=(0..3).firstOrNull{a.gx+DX[it]==b.gx&&a.gz+DZ[it]==b.gz}
    fun close(){glow.close();motes?.close();blocks?.close();backdrop?.close();gate.close();original.close();shadow.close();maps.close();sky.close();world.close();depth.close()}
}
