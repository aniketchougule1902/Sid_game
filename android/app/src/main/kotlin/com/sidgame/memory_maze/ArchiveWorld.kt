package com.sidgame.memory_maze

import kotlin.math.*
import kotlin.random.Random

/** Authored environment kit, built once per reached junction into its static VBO.
 * The silhouette and placement depend only on the local chapter/room seed, never on the solution. */
internal class ArchiveWorld(val realm:Int,val seed:Int) {
    private val chalk=arrayOf(Pig(.70f,.72f,.60f),Pig(.49f,.52f,.64f),Pig(.74f,.54f,.38f))[realm]
    private val basalt=arrayOf(Pig(.28f,.37f,.34f),Pig(.26f,.27f,.44f),Pig(.50f,.32f,.25f))[realm]
    private val brass=Pig(.94f,.65f,.28f,2)
    private val patina=Pig(.39f,.61f,.54f,2)
    private val ink=Pig(.27f,.31f,.31f,2)
    private val light=arrayOf(Pig(.32f,.87f,.70f,7),Pig(.59f,.68f,1f,7),Pig(1f,.53f,.17f,7))[realm]
    private val pi=3.14159265f
    private val tau=6.2831853f

    /** A genuinely curved tube, with transported radial frame and smooth per-vertex normals. */
    private fun pipe(b:MeshBuilder,line:List<V>,radii:List<Float>,c:Pig,sides:Int=7){
        if(line.size<2)return
        var axis=(line[1]-line[0]).unit()
        var norm=axis.cross(if(abs(axis.y)<.88f)V(0f,1f,0f)else V(1f,0f,0f)).unit()
        var prev=emptyList<V>();var normals=emptyList<V>();var distance=0f
        for(i in line.indices){
            val oldDistance=distance
            if(i>0){val d=line[i]-line[i-1];distance+=sqrt(d.x*d.x+d.y*d.y+d.z*d.z)}
            axis=(line[(i+1).coerceAtMost(line.lastIndex)]-line[(i-1).coerceAtLeast(0)]).unit()
            val binorm=axis.cross(norm).unit();norm=binorm.cross(axis).unit()
            val ns=(0..sides).map{j->val a=tau*j/sides;norm*cos(a)+binorm*sin(a)}
            val cur=ns.map{line[i]+it*radii[i]}
            if(i>0)for(j in 0 until sides){
                val u=j.toFloat()/sides;val v=(j+1f)/sides
                b.push(prev[j],normals[j],c,u,oldDistance*.36f);b.push(prev[j+1],normals[j+1],c,v,oldDistance*.36f);b.push(cur[j+1],ns[j+1],c,v,distance*.36f)
                b.push(prev[j],normals[j],c,u,oldDistance*.36f);b.push(cur[j+1],ns[j+1],c,v,distance*.36f);b.push(cur[j],ns[j],c,u,distance*.36f)
            }
            prev=cur;normals=ns
        }
    }
    /** Broken toroidal bronze wheel with offset bearings and raised hour indications. */
    private fun wheel(b:MeshBuilder,center:V,ra:Float,angle:Float,tilt:Float,start:Float,sweep:Float,width:Float,c:Pig,n:Int=35){
        val u=V(cos(angle),0f,sin(angle));val v=V(-sin(angle)*sin(tilt),cos(tilt),cos(angle)*sin(tilt))
        val curve=(0..n).map{i->val a=start+sweep*i/n;center+u*(ra*cos(a))+v*(ra*sin(a))}
        pipe(b,curve,List(n+1){width},c,6)
    }
    private fun lens(b:MeshBuilder,x:Float,y:Float,z:Float,r:Float,c:Pig){
        // Faceted double-convex optical core with distinct front/back surfaces.
        val front=V(x,y,z+r*.40f);val rear=V(x,y,z-r*.40f)
        for(i in 0 until 16){
            val a=i*tau/16;val t=(i+1)*tau/16
            val p=V(x+r*cos(a),y+r*sin(a),z);val q=V(x+r*cos(t),y+r*sin(t),z)
            b.tri(front,p,q,c.tone(.81f+.17f*sin(a+.8f)));b.tri(rear,q,p,c.tone(.71f))
        }
    }
    /** Three separately modeled landmarks: orrery, suspended optical resonator and broken heliostat. */
    fun landmark(b:MeshBuilder,x:Float,z:Float,level:Float,variant:Int,scale:Float){
        val model=MeshBuilder();val y=0f
        model.shaft(0f,-3.1f,0f,1.39f,1.82f,3.10f,basalt,10,.15f)
        model.shaft(0f,y,0f,1.81f,1.87f,.21f,chalk,12)
        model.shaft(0f,.21f,0f,1.21f,.91f,.21f,brass,10)
        when(variant%3){
            0->{
                for(sign in intArrayOf(-1,1)){
                    val side=sign.toFloat()
                    pipe(model,listOf(V(side*.84f,.39f,0f),V(side*1.07f,1.3f,0f),V(side*2.17f,2.22f,0f),V(side*2.25f,3.57f,0f)), listOf(.23f,.20f,.16f,.10f),patina,9)
                    model.shaft(side*2.25f,3.47f,0f,.19f,.18f,.28f,brass,9)
                }
                val center=V(0f,3.55f,0f)
                wheel(model,center,2.17f,0f,.10f,-.04f,tau,.105f,brass,46)
                wheel(model,center,1.80f,.85f,-.42f,0f,tau,.071f,patina,40)
                wheel(model,center,1.52f,-.69f,.79f,0f,tau,.060f,brass,40)
                for(k in 0 until 24){
                    val a=k*tau/24f;val tip=if(k%3==0)2.39f else 2.28f
                    model.beam(center+V(cos(a)*2.11f,sin(a)*2.11f,0f),center+V(cos(a)*tip,sin(a)*tip,0f),.047f,.09f,brass)
                }
                model.beam(V(-2.3f,3.55f,0f),V(2.3f,3.55f,0f),.08f,.08f,ink)
                lens(model,0f,3.55f,0f,.49f,light.copy(m=5))
                lens(model,0f,3.55f,.16f,.19f,light)
            }
            1->{
                // Four slightly leaning legs suspend a split-prism resonator in the air.
                for(k in 0..3){
                    val a=k*pi*.5f+.40f;val start=V(cos(a)*1.55f,.20f,sin(a)*1.55f)
                    val crown=V(cos(a)*.57f,4.75f,sin(a)*.57f)
                    pipe(model,listOf(start,V(cos(a)*1.36f,2.1f,sin(a)*1.36f),crown),listOf(.21f,.115f,.065f),patina,8)
                    model.beam(crown,V(0f,3.75f,0f),.035f,.035f,brass)
                }
                model.shaft(0f,1.16f,0f,0f,.86f,1.46f,light.copy(m=5),7,.2f)
                model.shaft(0f,2.62f,0f,.86f,.23f,1.11f,light.copy(m=5).tone(.8f),7,.2f)
                model.shaft(0f,2.58f,0f,.89f,.88f,.075f,brass,7,.2f)
                wheel(model,V(0f,2.62f,0f),1.31f,.15f,.94f,0f,tau,.06f,brass)
            }
            else->{
                // A cracked solar disc bolted to its tilted azimuth fork.
                for(s in intArrayOf(-1,1))model.beam(V(s*.87f,.31f,.07f),V(s*1.74f,2.88f,.13f),.28f,.31f,patina)
                val o=V(0f,3.09f,0f)
                wheel(model,o,1.83f,.08f,.16f,-.38f,5.59f,.165f,brass,44)
                wheel(model,o,1.31f,.08f,.16f,-.31f,5.28f,.064f,patina)
                for(k in 0..10){
                    val a=k*.49f-.22f
                    val p=o+V(1.70f*cos(a),1.70f*sin(a),0f)
                    model.beam(o+V(.43f*cos(a),.43f*sin(a),0f),p,if(k%2==0).13f else .06f,.08f,brass)
                }
                lens(model,0f,3.09f,0f,.52f,light.copy(m=5))
                lens(model,0f,3.09f,.18f,.20f,light)
            }
        }
        b.stamp(model.vertices(),x,level,z,-.19f,scale)
    }
    private fun frond(b:MeshBuilder,o:V,heading:Float,length:Float,lift:Float,r:Random){
        val f=V(cos(heading),0f,sin(heading));val side=V(-f.z,0f,f.x)
        val spine=(0..6).map{i->val t=i/6f;o+f*(length*t)+V(0f,lift*(1.8f*t-1.38f*t*t),0f)}
        pipe(b,spine,List(7){.024f*(1f-it*.12f)},Pig(.31f,.42f,.23f,1),4)
        for(i in 1..5)for(s in intArrayOf(-1,1)){
            val t=i/6f;val c=Pig(.30f+.12f*r.nextFloat(),.52f+.13f*r.nextFloat(),.31f,1)
            val base=spine[i];val len=length*(.10f+.15f*sin(pi*t));val mid=base+f*(len*.28f)+side*(s*len*.62f)+V(0f,.065f,0f)
            val tip=base+f*(len*.67f)+side*(s*len)+V(0f,-.067f,0f)
            val left=mid-f*(length*.027f);val right=mid+f*(length*.027f)
            b.tri(base,left,tip,c);b.tri(base,tip,right,c.tone(.80f))
        }
    }
    /** Hollow cast flood bell, model origin at hanging pivot. Profile is a closed inner/outer casting. */
    fun bellMesh():FloatArray{
        val b=MeshBuilder();val sides=28
        val profile=listOf(.105f to -.12f,.24f to -.20f,.34f to -.30f,.40f to -.52f,.48f to -.76f,.62f to -.93f,.66f to -1.01f,.60f to -1.09f,.54f to -1.07f,.46f to -.91f,.32f to -.68f,.23f to -.36f,.11f to -.27f)
        for(i in 0 until profile.lastIndex){
            val (r0,h0)=profile[i];val (r1,h1)=profile[i+1]
            for(j in 0 until sides){
                val a=j*tau/sides;val t=(j+1)*tau/sides
                val v=V(r0*cos(a),h0,r0*sin(a));val w=V(r1*cos(a),h1,r1*sin(a))
                val u=V(r0*cos(t),h0,r0*sin(t));val z=V(r1*cos(t),h1,r1*sin(t))
                // Profile descends: upper-current, upper-next, lower-next faces outward.
                b.quad(v,u,z,w,if(i==5||i==6)brass else if(i>7)ink else patina)
            }
        }
        for((rr,yy) in listOf(.385f to -.44f,.495f to -.77f,.63f to -.97f)){
            val pts=(0..sides).map{val a=it*tau/sides;V(rr*cos(a),yy,rr*sin(a))}
            pipe(b,pts,List(sides+1){.017f},brass,5)
        }
        b.shaft(0f,-1.14f,0f,.09f,.045f,.90f,ink,8)
        b.shaft(0f,-1.19f,0f,.055f,.13f,.09f,brass,10);b.shaft(0f,-1.10f,0f,.13f,.065f,.12f,brass,10)
        wheel(b,V(0f,-.09f,0f),.13f,0f,0f,0f,tau,.031f,brass,18)
        return b.vertices()
    }
    private fun pennant(b:MeshBuilder,x:Float,z:Float){
        val pigment=arrayOf(Pig(.27f,.49f,.40f,8),Pig(.37f,.40f,.66f,8),Pig(.70f,.37f,.20f,8))[realm]
        fun node(u:Float,v:Float):V{
            val rag=.15f*abs(sin(u*10f+.3f))+.10f*(1f-abs(u*2f-1f))
            return V(x+(u-.5f)*.66f,2.13f-v*(1.28f+rag),z+.05f*sin(u*8f+.44f)*v)
        }
        fun vert(u:Float,v:Float){b.push(node(u,v),V(0f,0f,1f),pigment,u,v)}
        for(i in 0..5)for(j in 0..6){
            val a=i/6f;val t=(i+1)/6f;val v=j/7f;val w=(j+1)/7f
            vert(a,v);vert(a,w);vert(t,w);vert(a,v);vert(t,w);vert(t,v)
        }
    }
    /** No playable path is changed: all dressing either hugs the slab or sits beyond its corners. */
    fun dress(b:MeshBuilder,r:Room,dirs:Set<Int>){
        val rand=Random(seed*37+r.id*167+realm*73)
        // The warning bell is story geography, not a direction marker. Its casting animates separately.
        val bx=r.x-2.86f;val bz=r.z-3.05f
        for(s in intArrayOf(-1,1)){val x=bx+s*.65f
            b.shaft(x,.06f,bz,.19f,.15f,.19f,chalk,8)
            b.beam(V(x,.22f,bz),V(x+s*.04f,2.41f,bz),.14f,.15f,patina)
            b.beam(V(x,1.86f,bz),V(bx+s*.23f,2.35f,bz),.065f,.075f,brass)
        }
        b.beam(V(bx-.78f,2.39f,bz),V(bx+.78f,2.39f,bz),.14f,.16f,brass)
        val px=r.x+3.25f;val pz=r.z-2.78f
        b.beam(V(px,.06f,pz),V(px,2.24f,pz),.07f,.08f,brass)
        b.beam(V(px-.04f,2.15f,pz),V(px+.78f,2.15f,pz),.055f,.07f,brass)
        pennant(b,px+.38f,pz)
        for(j in 0..3){
            val sx=if(j%2==0)-1f else 1f;val sz=if(j<2)-1f else 1f
            val x=r.x+sx*3.48f;val z=r.z+sz*3.48f
            // Suspended edge brackets, cracked drip cornice and bronze eyelets cast contact shadows.
            val p=V(x,.03f,z);val e=p+V(sx*.97f,-.35f,sz*.97f)
            b.beam(e,p+V(0f,-2.05f,0f),.23f,.22f,basalt)
            if(realm==0){
                for(i in 0..3)frond(b,p+V(sx*.21f,.09f,sz*.17f),j*1.53f+i*1.24f, .71f+rand.nextFloat()*.37f,.66f+rand.nextFloat()*.31f,rand)
                for(i in 0..1){val length=1.6f+rand.nextFloat()*1.35f;val pts=(0..7).map{k->
                    val t=k/7f;V(e.x+sin(t*6.2f+i)*.12f+i*.17f,e.y-length*t,e.z+cos(t*4f+i)*.13f)}
                    pipe(b,pts,List(8){.035f*(1f-it*.09f)},Pig(.40f,.47f,.27f,1),5)
                }
            }else if(realm==1){
                for(i in 0..3){
                    val xx=x+sx*(.32f+rand.nextFloat()*.68f);val zz=z+sz*(.32f+rand.nextFloat()*.7f)
                    val h=.42f+rand.nextFloat()*.92f;val radius=.09f+rand.nextFloat()*.11f
                    b.shaft(xx,-.19f,zz,radius,radius*.87f,h,light.copy(m=5).tone(.70f),5,.41f)
                    b.shaft(xx,h-.19f,zz,radius*.87f,0f,h*.37f,light.copy(m=5),5,.41f)
                }
            }else{
                for(i in 0..3){
                    val xx=x+sx*(.31f+i*.14f);val zz=z+sz*(.38f+rand.nextFloat()*.47f)
                    val h=.22f+rand.nextFloat()*.58f
                    b.beam(V(xx,-.16f,zz),V(xx+sx*.21f,h,zz+sz*.13f),.13f,.33f,basalt.tone(.87f+i*.07f))
                }
            }
        }
        // Landmark only in the north diagonal, kept away from the hero and from all four thresholds.
        val sign=if((r.id+seed)%2==0)1f else -1f
        val x=r.x+sign*(6.95f+rand.nextFloat()*.7f);val z=r.z-6.55f
        landmark(b,x,z,-1.37f,realm,.84f)
        // Broken retaining arches sit below the play plane. No route/other chamber is exposed.
        for(side in intArrayOf(-1,1)){
            for(i in 0..4){
                val a=.16f+pi*.82f*i/4;val t=.16f+pi*.82f*(i+1)/4f
                if(i==4)continue
                val xx=r.x+side*5.11f
                val p=V(xx,-3.85f+1.72f*sin(a),r.z+3.94f*cos(a));val q=V(xx,-3.85f+1.72f*sin(t),r.z+3.94f*cos(t))
                b.beam(p,q,.38f,.37f,chalk.tone(.71f))
            }
        }
        for(d in dirs){
            // Non-colour compass tally on each approach; intentionally no hint to the correct door.
            val dx=DX[d].toFloat();val dz=DZ[d].toFloat()
            for(i in 0..d){
                val s=(i-d*.5f)*.13f;val x0=r.x+dx*2.64f+dz*s;val z0=r.z+dz*2.64f-dx*s
                b.cub(x0,.063f,z0,if(dx==0f).046f else .22f,.016f,if(dx==0f).22f else .046f,brass)
            }
        }
    }
    /** Physical flooded observatory. Every pier sits at a world grid corner, not on a route.
     * Neighbouring rooms share the same architectural grid; changing chambers never tells the solution. */
    fun hall(b:MeshBuilder,r:Room){
        val masonry=arrayOf(Pig(.26f,.31f,.31f),Pig(.29f,.28f,.37f),Pig(.37f,.28f,.23f))[realm]
        val trim=Pig(.43f,.42f,.34f);val rib=Pig(.31f,.40f,.38f,2);val band=Pig(.66f,.47f,.23f,2)
        val beacon=Pig(.055f,.91f,.62f,7);val floor=Pig(.022f,.089f,.082f,9)
        // Water is below the plinth and bridges, never an opaque lid over the playable floor.
        val y=-2.08f;val half=52f
        b.quad(V(r.x-half,y,r.z-half),V(r.x-half,y,r.z+half),V(r.x+half,y,r.z+half),V(r.x+half,y,r.z-half),floor)
        fun arch(a:V,p:V,axis:V,side:V,broken:Boolean){
            val o=(a+p)*.5f
            for(i in 0 until 13){
                if(broken && i in 5..7)continue
                val t=(i+.035f)*pi/13f;val u=(i+.966f)*pi/13f
                fun face(ang:Float,rad:Float,thick:Float)=o+axis*(cos(ang)*rad)+V(0f,sin(ang)*rad*.67f,0f)+side*thick
                val h=if(i==6).80f else .54f
                val inner=6.22f;val outer=inner+h
                val a0=face(t,inner,-.49f);val a1=face(t,outer,-.49f);val a2=face(u,outer,-.49f);val a3=face(u,inner,-.49f)
                val b0=face(t,inner,.49f);val b1=face(t,outer,.49f);val b2=face(u,outer,.49f);val b3=face(u,inner,.49f)
                val c=if(i==6)band else masonry.tone(.93f+i%3*.10f)
                b.quad(a0,a1,a2,a3,c);b.quad(b3,b2,b1,b0,c);b.quad(a0,a3,b3,b0,trim);b.quad(a1,b1,b2,a2,c);b.quad(a3,a2,b2,b3,c)
                // Extruded moulded impost profile and brass inlay. Geometry, not painted stripes.
                for(sign in intArrayOf(-1,1)){
                    val v=sign.toFloat()
                    val low=inner+.10f;val high=inner+.23f
                    b.quad(face(t,low,v*.51f),face(t,high,v*.64f),face(u,high,v*.64f),face(u,low,v*.51f),trim)
                    b.quad(face(t,high,v*.64f),face(t,high+.067f,v*.51f),face(u,high+.067f,v*.51f),face(u,high,v*.64f),band.tone(.65f))
                    b.quad(face(t,outer-.055f,v*.51f),face(t,outer+.13f,v*.60f),face(u,outer+.13f,v*.60f),face(u,outer-.055f,v*.51f),masonry.tone(1.23f))
                }

            }
        }
        for(i in -2..1)for(j in -2..1){
            val gx=r.gx+i;val gz=r.gz+j;val x=(gx+.5f)*14f;val z=(gz+.5f)*14f;val ix=(gx*37+gz*19+1277) and 255
            val base=-3.15f;val summit=4.15f
            b.shaft(x,base,z,1.34f,1.22f,3.58f,masonry,10,.16f)
            b.shaft(x,.43f,z,1.25f,1.25f,.31f,trim,10,.16f)
            b.shaft(x,.74f,z,1.01f,.78f,3.35f,masonry.tone(1.08f),13,.16f)
            for(h in 0..4){
                val yy=.91f+h*.72f;val rr=1.055f-h*.043f
                b.shaft(x,yy,z,rr,rr-.019f,.081f,if(h==0||h==4)band else trim,13,.16f)
            }
            // Carved vertical flutes with caps, ravaged stone cornices and recessed dark seams.
            for(k in 0 until 12){
                val a=k*tau/12f+.16f;val u=V(cos(a),0f,sin(a));val c=if(k%3==0)trim else masonry.tone(1.48f)
                b.beam(V(x,.81f,z)+u*1.004f,V(x,3.96f,z)+u*.785f,.13f,.090f,c)
            }
            for(k in 0 until 7){
                val yy=.73f+k*.48f;val rr=1.01f-k*.033f
                b.shaft(x,yy,z,rr+.028f,rr+.028f,.026f,masonry.tone(.47f),20,.16f)
            }
            for(k in 0..3){
                val a=k*pi*.5f+.16f
                b.shaft(x+cos(a)*.91f,3.95f,z+sin(a)*.91f,.19f,.29f,.32f,trim,9)
                b.shaft(x+cos(a)*.91f,4.27f,z+sin(a)*.91f,.29f,.16f,.12f,band,9)
            }
            b.shaft(x,4.02f,z,.85f,1.13f,.34f,rib,10,.16f)
            b.shaft(x,4.36f,z,1.16f,1.11f,.25f,trim,10,.16f)
            if(ix%4!=0){b.shaft(x,4.61f,z,.72f,.57f,2.07f,masonry,10,.16f);b.shaft(x,6.68f,z,.62f,.69f,.21f,band,10,.16f)}
            // Traces of mineral inlay braid the piers and catch light through the broken dome.
            for(k in 0..3){val a=k*pi*.5f+.28f;val u=V(cos(a),0f,sin(a))
                b.beam(V(x,1.03f,z)+u*1.03f,V(x,3.83f,z)+u*.82f,.074f,.066f,patina)
            }
            if(ix%3==0){b.shaft(x,4.59f,z,.38f,.11f,.77f,beacon,7)}
            val o=V(x,summit,z)
            if(i<1)arch(o,V(x+14f,summit,z),V(1f,0f,0f),V(0f,0f,1f),ix%6==0)
            if(j<1)arch(o,V(x,summit,z+14f),V(0f,0f,1f),V(1f,0f,0f),ix%7==0)
            // Receding galleries, open slim lancets separated by worn piers; not the gameplay gates.
            if(j==-2||i==-2||i==1)for(k in 0..2){
                val xx=if(j==-2)x+(k-1)*2.80f else x
                val zz=if(j==-2)z else z+(k-1)*2.80f
                if(k!=1){b.shaft(xx,-2.6f,zz,.45f,.32f,5.76f,masonry.tone(.78f),8)
                    b.shaft(xx,3.17f,zz,.34f,.48f,.23f,rib,8)}
            }
        }
    }
    /** Same jade-lighted bezel on every selectable gate. Neither color nor intensity encodes a route. */
    fun gateLamps(b:MeshBuilder,r:Room,d:Int){
        val dx=DX[d].toFloat();val dz=DZ[d].toFloat()
        val o=V(r.x+dx*3.80f,0f,r.z+dz*3.80f);val across=V(dz,0f,-dx)
        val c=Pig(.048f,.98f,.61f,7)
        for(s in intArrayOf(-1,1)){
            val p=o+across*(s*1.34f)
            b.shaft(p.x,.27f,p.z,.28f,.22f,.52f,ink,8)
            b.shaft(p.x,.79f,p.z,.23f,.29f,.11f,brass,8)
            b.shaft(p.x,.90f,p.z,.15f,.19f,.28f,c,6)
            b.shaft(p.x,1.18f,p.z,.19f,.027f,.28f,c.tone(.83f),6)
        }
    }
    /** Layered dry-jointed masonry with arched aqueduct silhouettes, not generated rectangular towers. */
    fun horizon(b:MeshBuilder){
        val rng=Random(4912+realm)
        for(i in 0 until 9){
            val a=i*tau/9f+.12f;val dist=41f+rng.nextFloat()*19f
            val o=V(cos(a)*dist,-11f-rng.nextFloat()*4f,sin(a)*dist)
            val u=V(-sin(a),0f,cos(a))
            for(k in -1..1){
                val base=o+u*(k*6.2f);val h=11f+rng.nextFloat()*2.4f
                b.shaft(base.x,base.y,base.z,1.63f,1.02f,h,chalk.tone(.69f),8,.39f)
                b.shaft(base.x,base.y+h,base.z,1.28f,1.21f,.53f,brass.tone(.57f),8,.39f)
                if(k<1){
                    val right=base+u*6.2f
                    for(j in 0..8){
                        val p0=j*pi/9;val p1=(j+1)*pi/9
                        val center=(base+right)*.5f+V(0f,h-2.74f,0f)
                        val p=center+u*(3.1f*cos(p0))+V(0f,2.53f*sin(p0),0f)
                        val q=center+u*(3.1f*cos(p1))+V(0f,2.53f*sin(p1),0f)
                        b.beam(p,q,1.11f,.54f,chalk.tone(.66f))
                    }
                }
            }
        }
    }
}

