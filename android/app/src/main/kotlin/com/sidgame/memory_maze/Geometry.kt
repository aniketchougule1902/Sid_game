package com.sidgame.memory_maze

import android.opengl.GLES30.*
import kotlin.math.*
import java.nio.ByteBuffer
import java.nio.ByteOrder

internal data class V(val x:Float,val y:Float,val z:Float){
    operator fun plus(a:V)=V(x+a.x,y+a.y,z+a.z)
    operator fun minus(a:V)=V(x-a.x,y-a.y,z-a.z)
    operator fun times(k:Float)=V(x*k,y*k,z*k)
    fun cross(a:V)=V(y*a.z-z*a.y,z*a.x-x*a.z,x*a.y-y*a.x)
    fun unit():V { val l=sqrt(x*x+y*y+z*z);return if(l<.00001f)V(0f,1f,0f) else this*(1/l) }
}
internal data class Pig(val r:Float,val g:Float,val b:Float,val m:Int=0){
    fun tone(f:Float)=copy(r=r*f,g=g*f,b=b*f)
}
internal val stone=Pig(.69f,.73f,.74f,0)
internal val slate=Pig(.39f,.47f,.47f,0)
internal val pale=Pig(.87f,.87f,.82f,0)
internal val gold=Pig(.96f,.67f,.29f,2)
internal val iron=Pig(.52f,.56f,.55f,2)
internal val moss=Pig(.63f,.77f,.53f,1)
internal val amber=Pig(1f,.59f,.13f,7)
internal val jade=Pig(.17f,.92f,.83f,7)

internal class MeshBuilder(initial:Int=4096) {
    private var a=FloatArray(initial);var size=0;private set
    fun vertices()=a.copyOf(size)
    private fun reserve(n:Int){if(size+n>a.size)a=a.copyOf(maxOf(size+n,a.size*2))}
    fun push(p:V,n:V,c:Pig,u:Float,v:Float){
        reserve(12);a[size++]=p.x;a[size++]=p.y;a[size++]=p.z
        a[size++]=n.x;a[size++]=n.y;a[size++]=n.z
        a[size++]=c.r;a[size++]=c.g;a[size++]=c.b;a[size++]=u;a[size++]=v;a[size++]=c.m.toFloat()
    }
    fun tri(p:V,q:V,r:V,c:Pig){
        val n=(q-p).cross(r-p).unit()
        fun vert(v:V){
            val uv=when{abs(n.y)>.61f->Pair(v.x*.45f,v.z*.45f);abs(n.x)>abs(n.z)->Pair(v.z*.45f,-v.y*.45f);else->Pair(v.x*.45f,-v.y*.45f)}
            push(v,n,c,uv.first,uv.second)
        };vert(p);vert(q);vert(r)
    }
    fun quad(p:V,q:V,r:V,s:V,c:Pig){tri(p,q,r,c);tri(p,r,s,c)}
    fun cub(x:Float,y:Float,z:Float,w:Float,h:Float,d:Float,c:Pig,yaw:Float=0f){
        val co=cos(yaw);val si=sin(yaw)
        fun p(ix:Int,iy:Int,iz:Int):V{val xx=ix*w*.5f;val zz=iz*d*.5f;return V(x+xx*co+zz*si,y+iy*h,z-xx*si+zz*co)}
        val a=p(-1,0,-1);val b=p(1,0,-1);val e=p(1,0,1);val f=p(-1,0,1)
        val j=p(-1,1,-1);val k=p(1,1,-1);val l=p(1,1,1);val m=p(-1,1,1)
        quad(a,j,k,b,c);quad(b,k,l,e,c);quad(e,l,m,f,c);quad(f,m,j,a,c);quad(j,m,l,k,c);quad(f,a,b,e,c)
    }
    /** Rounded ashlar silhouette with non-planar corner chips and a beveled relief edge. */
    fun ashlar(x:Float,y:Float,z:Float,w:Float,h:Float,d:Float,c:Pig,chip:Float=.045f){
        val xx=w*.5f;val zz=d*.5f;val cut=chip.coerceIn(.008f,min(xx,zz)*.33f)
        val corners=listOf(-xx+cut to -zz,xx-cut to -zz,xx to -zz+cut,xx to zz-cut,
            xx-cut to zz,-xx+cut to zz,-xx to zz-cut,-xx to -zz+cut)
        fun p(i:Int,hh:Float,inset:Float)=V(x+corners[i].first*(1f-inset),hh,z+corners[i].second*(1f-inset))
        for(i in 0..7){val j=(i+1)%8
            val top=y+h;val bevel=y+h*.76f
            quad(p(i,y,0f),p(j,y,0f),p(j,bevel,0f),p(i,bevel,0f),c.tone(.83f))
            quad(p(i,bevel,0f),p(j,bevel,0f),p(j,top,.035f),p(i,top,.035f),c.tone(.96f))
            tri(V(x,top,z),p(j,top,.035f),p(i,top,.035f),c)
        }
    }
    /** Ring-stack frustum, counterclockwise orientation around Y. */
    fun shaft(x:Float,y:Float,z:Float,r0:Float,r1:Float,h:Float,c:Pig,segments:Int=12,phase:Float=0f,scaleZ:Float=1f){
        for(i in 0 until segments){
            val t=phase+i*6.2831853f/segments;val s=phase+(i+1)*6.2831853f/segments
            fun point(t:Float,r:Float,hh:Float)=V(x+cos(t)*r,y+hh,z+sin(t)*r*scaleZ)
            val a=point(t,r0,0f);val b=point(s,r0,0f);val d=point(t,r1,h);val e=point(s,r1,h)
            quad(a,d,e,b,c)
            if(r1>.0001f)tri(V(x,y+h,z),e,d,c)
            if(r0>.0001f)tri(V(x,y,z),a,b,c)
        }
    }
    fun beam(a:V,b:V,width:Float,depth:Float,c:Pig){
        val axis=(b-a).unit();val ref=if(abs(axis.y)>.96f)V(1f,0f,0f) else V(0f,1f,0f)
        val u=axis.cross(ref).unit()*(width*.5f);val v=axis.cross(u).unit()*(depth*.5f)
        val v0=a+u+v;val v1=a-u+v;val v2=a-u-v;val v3=a+u-v
        val h=b-a;quad(v0,v1,v1+h,v0+h,c);quad(v1,v2,v2+h,v1+h,c);quad(v2,v3,v3+h,v2+h,c);quad(v3,v0,v0+h,v3+h,c);quad(v0+h,v1+h,v2+h,v3+h,c)
    }
    fun ring(x:Float,y:Float,z:Float,r:Float,width:Float,c:Pig,n:Int=48){
        for(i in 0 until n){
            val a=6.2831853f*i/n;val b=6.2831853f*(i+1)/n
            fun p(t:Float,rr:Float)=V(x+cos(t)*rr,y,z+sin(t)*rr)
            quad(p(a,r),p(b,r),p(b,r+width),p(a,r+width),c)
        }
    }
    fun stamp(data:FloatArray,x:Float,y:Float,z:Float,yaw:Float=0f,scale:Float=1f){
        reserve(data.size);val cs=cos(yaw);val sn=sin(yaw)
        var i=0
        while(i<data.size){
            val xx=data[i];val zz=data[i+2];a[size++]=x+(xx*cs+zz*sn)*scale;a[size++]=y+data[i+1]*scale;a[size++]=z+(-xx*sn+zz*cs)*scale
            a[size++]=data[i+3]*cs+data[i+5]*sn;a[size++]=data[i+4];a[size++]=-data[i+3]*sn+data[i+5]*cs
            for(j in 6..11)a[size++]=data[i+j];i+=12
        }
    }
}
// All triangles are two sided (open GLB cloth and procedural stone undercuts).
internal class Batch(data:FloatArray){
    private val ids=IntArray(1);val count=data.size/12
    init{
        glGenBuffers(1,ids,0);glBindBuffer(GL_ARRAY_BUFFER,ids[0])
        val b=ByteBuffer.allocateDirect(data.size*4).order(ByteOrder.nativeOrder()).asFloatBuffer();b.put(data).position(0)
        glBufferData(GL_ARRAY_BUFFER,data.size*4,b,GL_STATIC_DRAW)
    }
    fun render(){
        if(count==0)return
        glBindBuffer(GL_ARRAY_BUFFER,ids[0])
        glVertexAttribPointer(0,3,GL_FLOAT,false,48,0);glEnableVertexAttribArray(0)
        glVertexAttribPointer(1,3,GL_FLOAT,false,48,12);glEnableVertexAttribArray(1)
        glVertexAttribPointer(2,3,GL_FLOAT,false,48,24);glEnableVertexAttribArray(2)
        glVertexAttribPointer(3,2,GL_FLOAT,false,48,36);glEnableVertexAttribArray(3)
        glVertexAttribPointer(4,1,GL_FLOAT,false,48,44);glEnableVertexAttribArray(4)
        glDrawArrays(GL_TRIANGLES,0,count)
    }
    fun close(){glDeleteBuffers(1,ids,0)}
}
