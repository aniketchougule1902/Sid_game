package com.sidgame.memory_maze

import android.opengl.GLES30.*
import android.content.res.AssetManager
import android.graphics.BitmapFactory
import android.graphics.Bitmap
import android.opengl.GLUtils
import java.nio.ByteBuffer

internal class Program(v:String,f:String) {
    val id:Int
    private val uniforms=HashMap<String,Int>()
    init{
        fun compile(type:Int,s:String):Int{val shader=glCreateShader(type);glShaderSource(shader,s);glCompileShader(shader);val ok=IntArray(1);glGetShaderiv(shader,GL_COMPILE_STATUS,ok,0);check(ok[0]!=0){glGetShaderInfoLog(shader)};return shader}
        val vs=compile(GL_VERTEX_SHADER,v);val fs=compile(GL_FRAGMENT_SHADER,f)
        id=glCreateProgram();glAttachShader(id,vs);glAttachShader(id,fs);glLinkProgram(id)
        val ok=IntArray(1);glGetProgramiv(id,GL_LINK_STATUS,ok,0);check(ok[0]!=0){glGetProgramInfoLog(id)}
        glDeleteShader(vs);glDeleteShader(fs)
    }
    fun u(k:String):Int=uniforms.getOrPut(k){glGetUniformLocation(id,k)}
    fun use(){glUseProgram(id)}
    fun mat(k:String,v:FloatArray){glUniformMatrix4fv(u(k),1,false,v,0)}
    fun vec(k:String,v:V){glUniform3f(u(k),v.x,v.y,v.z)}
    fun close(){glDeleteProgram(id)}
}

internal class Maps(assets:AssetManager){
    private val ids=IntArray(3)
    init{
        val names=listOf("stone","moss","metal","wood","cloth","crystal");val types=listOf("albedo","normal","roughness")
        glGenTextures(3,ids,0)
        val size=1024
        for(t in types.indices){
            glBindTexture(GL_TEXTURE_2D_ARRAY,ids[t]);glTexStorage3D(GL_TEXTURE_2D_ARRAY,11,GL_RGBA8,size,size,names.size)
            for(i in names.indices){
                val file="flutter_assets/assets/materials/"+names[i]+"_"+types[t]+".png"
                val bmp=try{assets.open(file).use{BitmapFactory.decodeStream(it)}}catch(_:Exception){null}
                val image=if(bmp==null){
                    Bitmap.createBitmap(size,size,Bitmap.Config.ARGB_8888).apply{eraseColor(when(t){0->0xffc2c0b4.toInt();1->0xff8080ff.toInt();else->0xffbbbbbb.toInt()})}
                }else if(bmp.width!=size||bmp.height!=size){Bitmap.createScaledBitmap(bmp,size,size,true).also{bmp.recycle()}}else bmp
                val rgba=if(image.config!=Bitmap.Config.ARGB_8888)image.copy(Bitmap.Config.ARGB_8888,false) else image
                val buffer=ByteBuffer.allocateDirect(size*size*4);rgba.copyPixelsToBuffer(buffer);buffer.position(0)
                glTexSubImage3D(GL_TEXTURE_2D_ARRAY,0,0,0,i,size,size,1,GL_RGBA,GL_UNSIGNED_BYTE,buffer)
                if(rgba!==image)rgba.recycle();image.recycle()
            }
            glTexParameteri(GL_TEXTURE_2D_ARRAY,GL_TEXTURE_MIN_FILTER,GL_LINEAR_MIPMAP_LINEAR);glTexParameteri(GL_TEXTURE_2D_ARRAY,GL_TEXTURE_MAG_FILTER,GL_LINEAR)
            glTexParameteri(GL_TEXTURE_2D_ARRAY,GL_TEXTURE_WRAP_S,GL_REPEAT);glTexParameteri(GL_TEXTURE_2D_ARRAY,GL_TEXTURE_WRAP_T,GL_REPEAT);glGenerateMipmap(GL_TEXTURE_2D_ARRAY)
        }
    }
    fun bind(){for(i in ids.indices){glActiveTexture(GL_TEXTURE0+i);glBindTexture(GL_TEXTURE_2D_ARRAY,ids[i])}}
    fun close(){glDeleteTextures(3,ids,0)}
}
internal class Shadow {
    val depth=IntArray(1);val fb=IntArray(1);val size=1536
    init{
        glGenTextures(1,depth,0);glBindTexture(GL_TEXTURE_2D,depth[0]);glTexImage2D(GL_TEXTURE_2D,0,GL_DEPTH_COMPONENT24,size,size,0,GL_DEPTH_COMPONENT,GL_UNSIGNED_INT,null)
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_NEAREST);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_NEAREST)
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_CLAMP_TO_EDGE);glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_CLAMP_TO_EDGE)
        glGenFramebuffers(1,fb,0);glBindFramebuffer(GL_FRAMEBUFFER,fb[0])
        glFramebufferTexture2D(GL_FRAMEBUFFER,GL_DEPTH_ATTACHMENT,GL_TEXTURE_2D,depth[0],0)
        glDrawBuffers(1,intArrayOf(GL_NONE),0);glReadBuffer(GL_NONE)
        check(glCheckFramebufferStatus(GL_FRAMEBUFFER)==GL_FRAMEBUFFER_COMPLETE){"Shadow buffer unsupported"}
        glBindFramebuffer(GL_FRAMEBUFFER,0)
    }
    fun close(){glDeleteTextures(1,depth,0);glDeleteFramebuffers(1,fb,0)}
}
internal const val DEPTH_V="""#version 300 es
layout(location=0) in vec3 aPos;layout(location=3) in vec2 aUV;layout(location=4) in float aMat;uniform mat4 uVP,uModel;uniform float uTime;
void main(){vec3 p=aPos;if(aMat>7.5 && aMat<8.5){float w=aUV.y*aUV.y;p.z+=w*(.12*sin(2.1*uTime+8.*aUV.x+1.9*aUV.y)+.05*sin(3.7*uTime+4.*aUV.y));p.x+=.043*w*sin(1.4*uTime+6.*aUV.y);}gl_Position=uVP*uModel*vec4(p,1.0);}
"""
internal const val DEPTH_F="""#version 300 es
precision mediump float;
void main(){}
"""
internal const val WORLD_V="""#version 300 es
layout(location=0) in vec3 aPos;layout(location=1) in vec3 aNormal;layout(location=2) in vec3 aColor;
layout(location=3) in vec2 aUV;layout(location=4) in float aMat;
uniform mat4 uVP,uModel,uShadowVP;uniform float uTime;
out vec3 wPos,wNormal,col;out vec2 uv;out vec4 lightPos;flat out int material;
void main(){
 vec3 pp=aPos,nn=aNormal;if(aMat>7.5 && aMat<8.5){float w=aUV.y*aUV.y;float angle=2.1*uTime+8.*aUV.x+1.9*aUV.y;pp.z+=w*(.12*sin(angle)+.05*sin(3.7*uTime+4.*aUV.y));pp.x+=.043*w*sin(1.4*uTime+6.*aUV.y);nn=normalize(vec3(-1.42*w*cos(angle),.1*w,1.));}
 vec4 world=uModel*vec4(pp,1.); wPos=world.xyz;wNormal=mat3(uModel)*nn;col=aColor;uv=aUV;
 material=int(aMat+.5);lightPos=uShadowVP*world;gl_Position=uVP*world;
}
"""
internal const val WORLD_F="""#version 300 es
precision highp float;precision highp sampler2DArray;
in vec3 wPos,wNormal,col;in vec2 uv;in vec4 lightPos;flat in int material;
out vec4 frag;
uniform sampler2DArray uAlbedo,uNormal,uRough;uniform sampler2D uShadow;
uniform vec3 uEye,uSky,uSun,uHero,uAfter;uniform float uTime,uOverview,uRealm,uAge;
const vec3 L=vec3(-.436436,.872872,-.218218);
float pcf(vec3 n){
 vec3 uvw=(lightPos.xyz/lightPos.w)*.5+.5;
 if(any(lessThan(uvw,vec3(.001)))||any(greaterThan(uvw,vec3(.999))))return 1.;
 float b=max(.00125,.00325*(1.-max(dot(n,L),0.)));float sum=0.;
 for(int x=-1;x<=1;x++) for(int y=-1;y<=1;y++)sum+=step(uvw.z-b,texture(uShadow,uvw.xy+vec2(x,y)*(1.7/float(textureSize(uShadow,0).x))).r);
 return sum/9.;
}
vec3 mappedNormal(vec3 n,vec3 sampleN){
 vec3 q1=dFdx(wPos),q2=dFdy(wPos);vec2 st1=dFdx(uv),st2=dFdy(uv);
 float det=st1.x*st2.y-st1.y*st2.x;
 if(abs(det)<1e-8)return n;
 vec3 t=(q1*st2.y-q2*st1.y)/det;t-=n*dot(n,t);
 if(dot(t,t)<1e-8)return n;t=normalize(t);
 vec3 b=normalize(cross(n,t))*sign(det)*sign(dot(cross(q1,q2),n));
 return normalize(t*sampleN.x*.64+b*sampleN.y*.64+n*max(sampleN.z,.1));
}
vec3 tone(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
void main(){
 vec3 n=normalize(wNormal);vec3 v=normalize(uEye-wPos);
 if(material==9){
   vec2 p=wPos.xz;float t=uTime;float f=pow(1.-clamp(v.y,.0,1.),3.);
   vec3 wn=normalize(vec3(.009*sin(p.y*3.9+p.x*.76-t*.51)+.007*sin(p.y*8.15-p.x*1.38+t*.61),1.,
                          .021*sin(p.x*3.31+p.y*.88+t*.67)+.012*cos(p.x*5.82-p.y*1.54-t*.53)));
   vec3 rr=reflect(-v,wn);vec2 q=p+rr.xz*(5.2/max(.13,rr.y));vec2 grid=abs(mod(q,14.)-7.);
   float oc=1.-.68*(1.-smoothstep(.60,1.25,length(grid)));
   float lines=exp(-3.6*min(grid.x,grid.y))*pow(max(0.,sin(q.x*.7+q.y*.5)),2.);
   vec3 color=mix(vec3(.012,.043,.043),uSky*.53+.014,f*.88+.08)*oc;
   float g=pow(max(dot(rr,normalize(vec3(-.40,.34,-.84))),0.),26.);
   color+=vec3(.92,.61,.23)*(g*.29+lines*.013);
   color+=vec3(.07,.23,.17)*exp(-dot(grid,grid)*.23)*(.12+.25*f);
   float dist=length(uEye-wPos);color=mix(color,uSky*.25,clamp((dist-19.)/100.,0.,.58));
   frag=vec4(pow(tone(color),vec3(.4545)),1.);return;
 }
 vec3 base=col;float rough=.76;float metal=.05;
 if(material<=5){
  vec3 texel=texture(uAlbedo,vec3(uv,float(material))).rgb;
  // Cloth carries authored dye in its glTF base factor: use the textile map for weave, not a second dark dye.
  base*=material==4?(.31+.87*pow(max(texel,vec3(.004)),vec3(1.65))):pow(max(texel,vec3(.004)),vec3(2.0))*1.15;
  n=mappedNormal(n,texture(uNormal,vec3(uv,float(material))).xyz*2.-1.);
  rough=clamp(texture(uRough,vec3(uv,float(material))).r,.19,.97);
  metal=material==2?.76:(material==5?.25:.025);
 }
 // Salt rubbed into metal edges, moisture pooled on upward-facing paving, soft sediment in seams.
 float floorSurface=smoothstep(.72,.95,n.y)*(1.-smoothstep(.08,.38,abs(wPos.y)));
 if(material==0 && uOverview<.5){
   float quarry=sin(wPos.x*1.9+wPos.z*.58)*sin(wPos.z*.94-wPos.x*.37)+.27*sin(wPos.x*5.21+wPos.z*2.28);
   float damp=smoothstep(.11,.72,quarry)*floorSurface*(uRealm<.5?.89:(uRealm<1.5?.62:.18));
   base*=1.-.37*damp;rough=mix(rough,.16,damp);metal+=damp*.13;
 }
 if(material==8){
   if(!gl_FrontFacing)n=-n;float stripe=1.-smoothstep(.014,.029,abs(abs(uv.x-.5)-.36));
   float lozenge=abs(uv.x-.5)*2.9+abs(uv.y-.43)*3.8;
   float pattern=1.-smoothstep(.036,.075,abs(lozenge-.76));
   base=mix(col,vec3(.91,.69,.36),max(stripe,pattern)*.85);
   base*=.61+.36*texture(uAlbedo,vec3(uv*vec2(1.4,3.),4.)).r;rough=.90;metal=.004;
 }
 if(material==2){float edge=pow(1.-max(dot(n,v),0.),2.);base*=.86+edge*.29;}
 vec3 h=normalize(v+L);float nv=max(dot(n,v),.005),nl=max(dot(n,L),0.),nh=max(dot(n,h),0.),hv=max(dot(h,v),0.);
 float aa=pow(rough,4.);float d=aa/(3.14159*pow(nh*nh*(aa-1.)+1.,2.)+.0002);
 float k=(rough+1.)*(rough+1.)*.125;float g=(nv/(nv*(1.-k)+k))*(nl/(nl*(1.-k)+k));
 vec3 f0=mix(vec3(.043),base,metal);vec3 F=f0+(1.-f0)*pow(1.-hv,5.);
 vec3 spec=d*g*F/max(4.*nv*nl,.001);
 float sh=uOverview>.5?1.:pcf(n);
 vec3 ambient=mix(vec3(.025,.041,.054),uSky*.47+vec3(.061),n.y*.5+.5);
 float ao=.65+.35*smoothstep(-2.,1.3,wPos.y);
 vec2 roomLocal=abs(mod(wPos.xz+7.,14.)-7.);
 float corner=length(roomLocal-vec2(3.82));
 float contact=exp(-corner*corner*1.5)*exp(-max(0.,wPos.y)*3.);
 ao*=1.-.28*contact;
 vec3 c=base*ambient*ao+(base*(1.-metal)*.68+spec)*uSun*nl*(.06+sh*.94);
 // Subtle grazing sky reflection along worn lips of stone and bronze.
 c+=uSky*(.05+.22*metal)*pow(1.-nv,3.)*(.5+n.y*.35);
 vec3 toLamp=(uHero+vec3(.38,1.14,.18))-wPos;float ld=length(toLamp);
 c+=base*vec3(.95,.43,.13)*max(dot(n,normalize(toLamp)),.12)/(1.+.85*ld*ld);
 vec2 local=mod(wPos.xz+7.,14.)-7.;
 vec3 toTorch=vec3(3.82-abs(local.x),2.14-wPos.y,3.82-abs(local.y));
 float td=length(toTorch);
 c+=base*vec3(1.,.54,.18)*(.83+.17*sin(uTime*3.4+floor(wPos.x*.07)))/(1.+.57*td*td);
 if(material==7)c=col*(2.35+.13*sin(uTime*2.+wPos.y*2.));
 if(material==5){float fres=pow(1.-nv,2.);c+=base*(.18+.9*fres)+uSky*vec3(.11,.20,.29)*fres;}
 // Thin, expanding afterimage printed on the stone only after a completed traversal.
 if(uAge<1.8 && uOverview<.5 && abs(uAfter.y)>.5){
   float rr=length(wPos.xz-uAfter.xz);float x=rr-.22-uAge*3.15;
   float band=exp(-65.*x*x)*(1.-smoothstep(.3,1.8,uAge))*floorSurface;
   c+=(uAfter.y>0.?vec3(.19,.76,.57):vec3(.94,.27,.08))*band*.95;
 }
 // Consistent bounced fill beneath heroic silhouettes, with a little sky on wetted surfaces.
 c+=floorSurface*uSky*(1.-rough)*(1.-rough)*(.19+.46*pow(1.-nv,2.));
 float dist=length(uEye-wPos);
 float fog=(1.-exp(-dist*mix(.017,.00065,uOverview)))*.43;
 if(uOverview<.5)fog+=.18*(1.-smoothstep(-.1,1.6,wPos.y))*(1.-exp(-dist*.025));
 // The fractured arcade lets shafts of amber sunlight break up the broad courtyard.
 if(uOverview<.5 && material!=7){
   float streak=.5+.5*sin(wPos.x*.46+wPos.z*.19+.33*sin(wPos.z*.80));
   c*=mix(.64,1.08,smoothstep(.18,.87,streak));
 }
 c=mix(c,uSky*.42,fog);
 // Print-like split tone keeps warm metal and cool stone distinguishable on a small display.
 vec3 film=pow(tone(max(c,vec3(.0001))),vec3(.4545));
 float weight=.5+.5*(1.-uOverview);float lum=dot(film,vec3(.2126,.7152,.0722));
 film=mix(vec3(lum),film,1.05);film+=weight*vec3(-.006,.003,.009)*(1.-lum);
 frag=vec4(clamp(film,0.,1.),1.);
}
"""
internal const val SKY_V="""#version 300 es
out vec2 p;
void main(){vec2 a=vec2(float((gl_VertexID<<1)&2),float(gl_VertexID&2));p=a*2.-1.;gl_Position=vec4(p,.9999,1.);}
"""
internal const val SKY_F="""#version 300 es
precision highp float;
in vec2 p;out vec4 frag;uniform mat4 uInv;uniform vec3 uEye,uSky,uSun;uniform float uTime,uOverview,uRealm;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.54);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 s){return noise(s)*.54+noise(s*2.07)*.28+noise(s*4.19)*.13+noise(s*8.4)*.05;}
void main(){
 vec4 w=uInv*vec4(p,.96,1.);vec3 ray=normalize(w.xyz/w.w-uEye);float y=ray.y;
 vec3 sky=mix(uSky*.35,uSky*1.16+uSun*.085,exp(-abs(y)*3.3));
 float az=atan(ray.z,ray.x);float cloud=fbm(ray.xz*(3.9/max(.12,abs(y)+.14))+vec2(uTime*.006,0.));
 sky+=vec3(.10,.115,.125)*smoothstep(.5,.85,cloud)*smoothstep(-.2,.3,y);
 float solar=max(dot(ray,normalize(vec3(-.58,.28,-.75))),0.);
 sky+=uSun*(.10*pow(solar,11.)+.44*pow(solar,220.)+1.8*smoothstep(.9985,.9995,solar));
 if(y<.25){
  float ridge=fbm(vec2(az*9.,4.))*.23-.055;
  float distant=fbm(vec2(az*39.,y*11.));
  vec3 distantHaze=uSky*(.58+.21*distant);
  sky=mix(sky,distantHaze,(1.-smoothstep(ridge-.012,ridge+.019,y)));
  float nearR=fbm(vec2(az*13.+4.,2.))*.21-.17;sky=mix(sky,uSky*(.28+.17*fbm(vec2(az*42.,y*18.))),(1.-smoothstep(nearR-.008,nearR+.015,y)));
 }
 // Distant cloud ocean is anchored to the world rather than to screen coordinates.
 if(y<-.015 && uOverview<.5){
   vec2 at=uEye.xz+ray.xz*min(210.,(-12.-uEye.y)/min(ray.y,-.035));
   float ribbons=fbm(at*vec2(.049,.024)+vec2(.016*uTime,.003*uTime));
   float banks=smoothstep(.26,.79,ribbons);
   vec3 bounce=mix(uSky*.40,uSky*.97+uSun*.055,banks);
   sky=mix(sky,bounce,.42*(1.-smoothstep(-.48,-.015,y)));
 }
 if(uRealm>0.5 && uRealm<1.5 && y>.07 && uOverview<.5){
   vec2 atlas=vec2(az*108.,y*144.);vec2 cell=floor(atlas);
   float star=step(.987,hash(cell))*exp(-35.*dot(fract(atlas)-.5,fract(atlas)-.5));
   sky+=vec3(.42,.55,.78)*star*smoothstep(.07,.25,y);
 }
 float mist=fbm(ray.xz*4.+uEye.xz*.018+vec2(uTime*.006,0.));
 sky=mix(sky,uSky*(.37+.42*mist),(1.-smoothstep(-.70,-.05,y)));
 sky=mix(sky,uSky*.37+.12*vec3(mist),uOverview*.68);
 float vign=1.-.17*dot(p*vec2(.68,.56),p*vec2(.68,.56));frag=vec4(pow(max(vec3(.0002),sky*vign),vec3(.65)),1.);
}
"""

internal const val GLOW_V="""#version 300 es
layout(location=0) in vec3 anchor;layout(location=1) in vec3 tint;layout(location=2) in vec3 prop;
uniform mat4 uVP;uniform float uHeight,uTime,uGateAge;uniform vec3 uGate;out vec3 color;out float strength;flat out int kind;
void main(){
 vec3 pos=anchor;kind=int(prop.z+.5);
 if(kind==1){pos+=vec3(sin(uTime*.38+anchor.x)*.26,sin(uTime*.52+anchor.z)*.32,cos(uTime*.32+anchor.y)*.24);}
 if(kind==2){float age=fract(uTime*.46+anchor.x*.139+anchor.z*.793);pos.y+=age*1.38;pos.xz+=vec2(sin(5.*age+anchor.z),cos(4.*age+anchor.x))*.15;}
 if(kind==3){pos.xz+=vec2(sin(uTime*.17+anchor.x)*.65,cos(uTime*.13+anchor.z)*.35);}
 if(kind==0){pos.y+=sin(uTime*3.5+pos.x)*.035;}
 gl_Position=uVP*vec4(pos,1.);
 gl_PointSize=clamp(prop.x*uHeight/max(.1,gl_Position.w),2.,144.);
 color=tint;
 if(kind==4){
   bool nearGate=distance(anchor.xz,uGate.xz)<1.48 && abs(uGate.y)>.5 && uGateAge<1.07;
   float front=clamp(3.55*uGateAge,0.,2.83);
   strength=nearGate?prop.y*exp(-2.8*abs(anchor.y-front))*(1.-smoothstep(.50,1.07,uGateAge)):0.;
   color=uGate.y<0.?vec3(1.,.27,.095):vec3(.47,.98,.76);
   if(strength<.002)gl_Position=vec4(3.,3.,3.,1.);
 }else if(kind==2)strength=prop.y*(1.-fract(uTime*.46+anchor.x*.139+anchor.z*.793));
 else if(kind==3)strength=prop.y*(.70+.23*sin(uTime*.52+anchor.z));
 else strength=prop.y*(kind==0?.88+.12*sin(uTime*5.1+pos.z):.58+.42*sin(uTime*.8+pos.x));
}
"""
internal const val GLOW_F="""#version 300 es
precision mediump float;
in vec3 color;in float strength;flat in int kind;out vec4 frag;
void main(){
 vec2 v=gl_PointCoord*2.-1.;float d=dot(v,v);if(d>1.)discard;
 if(kind==3){vec2 h=v*vec2(.93,2.66);float haze=exp(-2.9*dot(h,h))*(1.-smoothstep(.45,1.,d));frag=vec4(color*strength*haze,0.);return;}
 float light=kind==0?exp(-4.6*d)*(1.-smoothstep(.48,1.,d)):exp(-6.5*d)*(1.-d);
 frag=vec4(color*strength*light,0.);
}
"""
internal class Motes(data:FloatArray){
 private val id=IntArray(1);private val count=data.size/9
 init{glGenBuffers(1,id,0);glBindBuffer(GL_ARRAY_BUFFER,id[0]);val buf=ByteBuffer.allocateDirect(data.size*4).order(java.nio.ByteOrder.nativeOrder()).asFloatBuffer();buf.put(data).position(0);glBufferData(GL_ARRAY_BUFFER,data.size*4,buf,GL_STATIC_DRAW)}
 fun draw(){glBindBuffer(GL_ARRAY_BUFFER,id[0]);for(i in 0..2){glEnableVertexAttribArray(i);glVertexAttribPointer(i,3,GL_FLOAT,false,36,i*12)};glDisableVertexAttribArray(3);glDisableVertexAttribArray(4);glDrawArrays(GL_POINTS,0,count)}
 fun close(){glDeleteBuffers(1,id,0)}
}

