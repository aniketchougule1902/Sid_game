package com.sidgame.memory_maze

import kotlin.math.*
import kotlin.random.Random

internal val DX=intArrayOf(0,1,0,-1)
internal val DZ=intArrayOf(-1,0,1,0)
internal data class Room(val id:Int,val gx:Int,val gz:Int,val parent:Int?,val doors:Map<Int,Int>){
 val x:Float get()=gx*14f;val z:Float get()=gz*14f
}
internal fun Map<*,*>.int(k:String, fallback:Int=0)=(this[k] as? Number)?.toInt()?:fallback
internal fun Map<*,*>.num(k:String, fallback:Float=0f)=(this[k] as? Number)?.toFloat()?:fallback
internal fun roots(raw:List<*>):Map<Int,Room>{
 val rooms=HashMap<Int,Room>()
 for(any in raw){
   val c=any as? Map<*,*>?:continue
   val id=c.int("id");val ds=HashMap<Int,Int>()
   (c["doors"] as? List<*>)?.forEach{val d=it as? Map<*,*>;if(d!=null)ds[d.int("dir")]=d.int("to")}
   val p=(c["parent"] as? Number)?.toInt()
   if(p!=null)rooms[id]=Room(id,c.int("x"),c.int("y"),p,ds)
 };return rooms
}
internal class Architect(val realm:Int,val seed:Int){
    val accent=listOf(jade,Pig(.75f,.33f,1f,7),amber)[realm]
    val cream=listOf(pale,Pig(.78f,.75f,.88f,0),Pig(.92f,.79f,.66f,0))[realm]
    val rock=listOf(slate,Pig(.42f,.37f,.53f,0),Pig(.53f,.40f,.38f,0))[realm]
    fun room(b:MeshBuilder,r:Room,dirs:Set<Int>,detail:Boolean,start:Boolean=false,end:Boolean=false){
        val x=r.x;val z=r.z;val rand=Random(seed xor (r.id*9973+19));val s=4.4f
        // Large battered octagonal plinth, dark shadow-course and chiseled cornice.
        b.shaft(x,-4.15f,z,3.0f,5.07f,3.15f,rock,8,.392699f)
        b.shaft(x,-1.08f,z,4.98f,5.04f,.39f,rock.tone(.86f),8,.392699f)
        b.shaft(x,-.69f,z,5.04f,5.26f,.22f,cream.tone(.82f),8,.392699f)
        b.shaft(x,-.47f,z,5.26f,5.18f,.37f,rock,8,.392699f)
        b.shaft(x,-.12f,z,5.16f,5.14f,.12f,cream,8,.392699f)
        if(!detail){
            b.shaft(x,.008f,z,2.85f,2.85f,.025f,if(end)Pig(.94f,.55f,.16f,7) else if(start)jade else cream,8,.392699f)
            for(d in dirs){val dx=DX[d].toFloat();val dz=DZ[d].toFloat()
                val xx=x+dx*4.24f;val zz=z+dz*4.24f
                b.cub(xx,.01f,zz,if(dx==0f)2.9f else .28f,.15f,if(dx==0f).28f else 2.9f,gold)
            }
            if(start||end)marker(b,x,z,start);return
        }
        // Laid ashlar pavement; fine gaps and polished inlaid meridian compass.
        for(i in -3..3)for(j in -3..3){
            val xx=i*1.25f+(if(j%2!=0).29f else 0f);val zz=j*1.25f
            if(abs(xx)+abs(zz)>7.37f)continue
            b.ashlar(x+xx,.005f,z+zz,1.22f,.042f,1.219f,(if(rand.nextFloat()<.13f && realm==0)moss else cream).tone(.62f+.31f*rand.nextFloat()),.022f+rand.nextFloat()*.047f)
        }
        // Overlapping chisel-cut stone courses around the perimeter; individual faces and mortar shade.
        for(k in 0..7){
            val a=(k+.5f)*.7853982f
            for(course in 0..2){
                val radius=4.68f-(course*.16f)
                val side=V(-sin(a),0f,cos(a))
                val o=V(x+radius*cos(a),-.45f-course*.48f,z+radius*sin(a))
                for(col in -1..1){
                    val pp=o+side*(col*1.04f+(if(course%2==0)0f else .09f))
                    b.cub(pp.x,pp.y,pp.z,1.00f,.34f,.26f,rock.tone(.82f+rand.nextFloat()*.26f),a+1.5707963f)
                }
            }
        }
        b.ring(x,.052f,z,2.13f,.055f,gold);b.ring(x,.053f,z,1.95f,.035f,iron)
        b.shaft(x,.046f,z,.61f,.61f,.018f,rock,12)
        b.ring(x,.067f,z,.49f,.05f,gold,24)
        for(d in 0..3){
            val a=d*1.5707963f
            fun p(xx:Float,zz:Float)=V(x+xx*cos(a)+zz*sin(a),.062f,z-xx*sin(a)+zz*cos(a))
            b.tri(p(0f,-1.95f),p(-.22f,-.53f),p(0f,-.73f),gold)
            b.tri(p(0f,-1.95f),p(0f,-.73f),p(.22f,-.53f),cream)
            if(d !in dirs){
                val dx=DX[d];val dz=DZ[d]
                for(j in -2..2){
                    val xx=x+dx*s+j*dz*1.35f;val zz=z+dz*s+j*dx*1.35f;val h=.41f+rand.nextFloat()*.47f
                    b.cub(xx,.04f,zz,if(dx==0)1.29f else .52f,h,if(dx==0).52f else 1.29f,rock)
                    b.cub(xx,h+.04f,zz,if(dx==0)1.35f else .62f,.115f,if(dx==0).62f else 1.35f,cream.tone(.82f))
                }
            }
        }
        // Symmetry is deliberately broken: offsets, foliage and cracked outcrops differ per junction.
        for(i in 0..3){
            val xx=x+if(i%2==0)-3.82f else 3.82f;val zz=z+if(i<2)-3.82f else 3.82f
            if(i==0||i==3)brazier(b,xx,zz)else{
                b.shaft(xx,.015f,zz,.51f,.46f,.24f,cream,8);b.shaft(xx,.24f,zz,.34f,.245f,.64f,rock,8)
                b.shaft(xx,.88f,zz,.36f,.28f,.18f,cream,8)
                if(realm==0)fern(b,xx,1.05f,zz,rand)
                else{
                    for(j in 0..3){val ox=(rand.nextFloat()-.5f)*.53f;val oz=(rand.nextFloat()-.5f)*.53f
                        val h=.36f+rand.nextFloat()*.62f;b.shaft(xx+ox,1.05f,zz+oz,.13f,.14f,h*.6f,accent.copy(m=5),5);b.shaft(xx+ox,1.05f+h*.6f,zz+oz,.14f,.0f,h*.4f,accent,5)}
                }
            }
        }
        for(k in 0 until 7){
            val a=rand.nextFloat()*6.2832f;val px=x+cos(a)*4.35f;val pz=z+sin(a)*4.35f
            if(dirs.any{abs(px-x-DX[it]*4f)+abs(pz-z-DZ[it]*4f)<2.1f})continue
            b.shaft(px,.052f,pz,.18f+rand.nextFloat()*.25f,.13f,.16f+rand.nextFloat()*.18f,rock,5,rand.nextFloat()*2f)
            if(realm==0 && k%3==0)fern(b,px,.08f,pz,rand)
        }
    }
    private fun fern(b:MeshBuilder,x:Float,y:Float,z:Float,r:Random){
        for(k in 0..6){val a=k*.915f+r.nextFloat()*.45f;val l=.38f+r.nextFloat()*.52f;val tip=V(x+cos(a)*l,y+.15f+r.nextFloat()*.52f,z+sin(a)*l)
            val root=V(x,y,z);val mid=(tip+root)*.5f+V(0f,.18f,0f);val side=V(-sin(a)*.075f,0f,cos(a)*.075f)
            val c=Pig(.36f+r.nextFloat()*.22f,.69f,.35f,1);b.tri(root,mid+side,tip,c);b.tri(root,tip,mid-side,c.tone(.77f))
        }
    }
    private fun brazier(b:MeshBuilder,x:Float,z:Float){
        b.shaft(x,.03f,z,.51f,.49f,.25f,cream,8);b.shaft(x,.28f,z,.38f,.23f,.23f,rock,8)
        b.shaft(x,.51f,z,.23f,.18f,.82f,rock,8);b.shaft(x,1.27f,z,.25f,.29f,.14f,gold,8)
        b.shaft(x,1.4f,z,.22f,.43f,.27f,iron,12);b.shaft(x,1.67f,z,.45f,.38f,.07f,gold,12)
        // Hot coals below the animated flame particle, not a solid emission triangle.
        for(k in 0..8){
            val a=k*2.399963f;val rad=.07f+(.11f*(k%3))
            val xx=x+rad*cos(a);val zz=z+rad*sin(a)
            b.shaft(xx,1.70f,zz,.079f,.031f,.073f+.026f*(k%3),Pig(.88f,.18f,.026f,7),7,a)
            b.shaft(xx,1.69f,zz,.11f,.083f,.048f,iron.tone(.35f),7,a)
        }
        for(i in 0..7){val a=i*.7853982f;b.beam(V(x+.38f*cos(a),1.70f,z+.38f*sin(a)),V(x+.30f*cos(a),1.94f,z+.30f*sin(a)),.038f,.048f,iron)}
    }
    private fun marker(b:MeshBuilder,x:Float,z:Float,start:Boolean){
        // Large physical S/E in the overhead survey; the labels remain legible at phone scale.
        val h=.10f;val w=.29f;val ink=Pig(.026f,.04f,.05f,6);val l=1.32f
        fun bar(xx:Float,zz:Float,ww:Float,dd:Float)=b.cub(x+xx,h,z+zz,ww,.06f,dd,ink)
        bar(0f,-1.51f,2*l+w,w);bar(0f,0f,2*l+w,w);bar(0f,1.51f,2*l+w,w)
        bar(-l,-.75f,w,1.52f);bar(if(start)l else -l,.75f,w,1.52f)
    }
    fun bridge(b:MeshBuilder,source:Room,dir:Int,long:Boolean,detail:Boolean,shortStub:Boolean=false){
        val a=if(detail)4.07f else 4.18f;val end=if(shortStub)5.78f else if(long)10.05f else 8.10f
        val dirX=DX[dir];val dirZ=DZ[dir]
        fun point(step:Float,side:Float,h:Float)=V(source.x+dirX*step+dirZ*side,h,source.z+dirZ*step-dirX*side)
        val mid=(a+end)*.5f;val l=end-a
        val p=point(mid,0f,0f)
        b.cub(p.x,-.47f,p.z,if(dirX==0)2.56f else l,.48f,if(dirX==0)l else 2.56f,rock)
        val n=if(detail)max(2,(l/.56f).toInt()) else 1
        for(j in 0 until n){val v=point(a+(j+.5f)*l/n,0f,0f)
            b.cub(v.x,.005f,v.z,if(dirX==0)2.44f else l/n-.027f,.047f,if(dirX==0)l/n-.027f else 2.44f,(if(j%4==0)gold.tone(.7f) else cream.tone(.8f)))}
        for(side in floatArrayOf(-1.17f,1.17f)){
            b.beam(point(a,side,.08f),point(end,side,.08f),.12f,.12f,iron)
            if(detail && !shortStub){val posts=max(2,(l/2f).toInt()+1)
                for(j in 0 until posts){val s=a+j*l/(posts-1);val v=point(s,side,0f)
                    b.shaft(v.x,.05f,v.z,.135f,.102f,.72f,rock,6);b.shaft(v.x,.77f,v.z,.15f,.115f,.10f,gold,6)
                    if(j<posts-1){val e=s+l/(posts-1);b.beam(point(s,side,.69f),point((s+e)*.5f,side,.49f),.035f,.035f,iron);b.beam(point((s+e)*.5f,side,.49f),point(e,side,.69f),.035f,.035f,iron)}
                }
            }
        }
    }
    fun gateRune(b:MeshBuilder,r:Room,d:Int){
        val x=r.x+DX[d]*3.42f;val z=r.z+DZ[d]*3.42f
        val g=listOf(jade,amber,Pig(.81f,.36f,1f,7),Pig(.58f,.86f,.33f,7))[d]
        b.ring(x,.066f,z,.49f,.065f,g,16)
        val dx=DX[d].toFloat();val dz=DZ[d].toFloat()
        b.tri(V(x+dx*.45f,.075f,z+dz*.45f),V(x-dx*.23f+dz*.24f,.075f,z-dz*.23f-dx*.24f),V(x-dx*.23f-dz*.24f,.075f,z-dz*.23f+dx*.24f),g)
    }
    fun skyline(b:MeshBuilder,cinema:Boolean){
        val rnd=Random(10177+realm*71)
        for(i in 0 until 25){
            val a=i*6.2831853f/25f;val rad=35+rnd.nextFloat()*67;val x=cos(a)*rad;val z=sin(a)*rad;val depth=-20f-rnd.nextFloat()*13
            val width=3f+rnd.nextFloat()*8;val height=6f+rnd.nextFloat()*13
            b.shaft(x,depth-5,z,width*.76f,width,height,rock.tone(.54f),7,rnd.nextFloat())
            b.shaft(x,depth+height-5,z,width,width*.7f,1.3f,rock.tone(.65f),7)
            if(i%3==0){val top=depth+height-3.7f;for(k in 0..2){
                val xx=x+(k-1)*2.7f;val h=3f+rnd.nextFloat()*6
                b.shaft(xx,top,z,.62f,.53f,h,cream.tone(.59f),8);b.shaft(xx,top+h,z,.84f,.79f,.3f,rock,8)
            }}
        }
        if(cinema){
            // Deliberate colonnade frames the hero like an expedition diorama.
            for(side in intArrayOf(-1,1))for(j in 0..2){
                val x=side*(6.7f+j*.85f);val z=-4.3f-j*4.4f
                b.shaft(x,-4f,z,1.35f,1.18f,4.12f,rock,8)
                b.shaft(x,.12f,z,1.1f,.97f,.43f,cream,8);b.shaft(x,.55f,z,.81f,.72f,4.5f,cream,14)
                b.shaft(x,5.05f,z,.78f,1.08f,.54f,cream,8);b.shaft(x,5.59f,z,1.14f,1.12f,.26f,gold.tone(.82f),8)
            }
        }
    }
}
