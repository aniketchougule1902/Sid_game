package com.sidgame.memory_maze

import android.content.res.AssetManager
import android.opengl.Matrix
import org.json.JSONArray
import org.json.JSONObject
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.*

internal class Glb(private val assets:AssetManager,filename:String,val dynamic:Boolean){
    private val bytes=assets.open("flutter_assets/assets/models/"+filename).use{it.readBytes()}
    private val bin=ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
    private val json:JSONObject
    private val base:Int
    private data class Node(val mesh:Int,val parent:Int,var t:FloatArray,var r:FloatArray,var s:FloatArray,val baseMatrix:FloatArray?,val local:FloatArray=FloatArray(16),val world:FloatArray=FloatArray(16),val restT:FloatArray=t.copyOf(),val restR:FloatArray=r.copyOf(),val restS:FloatArray=s.copyOf())
    private data class Track(val node:Int,val path:String,val times:FloatArray,val values:FloatArray,val comps:Int)
    private val nodes:Array<Node>
    private val buffers:Array<FloatArray>
    private val batches:Array<Batch>?
    private var lastClip:String?=null
    private val tracks=HashMap<String,List<Track>>()
    private fun arr(obj:JSONObject,key:String,default:FloatArray):FloatArray{val a=obj.optJSONArray(key)?:return default;return FloatArray(a.length()){a.getDouble(it).toFloat()}}
    init{
        require(bin.getInt(0)==0x46546c67 && bin.getInt(4)==2){"Not glTF 2.0: "+filename}
        val len=bin.getInt(12);json=JSONObject(String(bytes,20,len,Charsets.UTF_8));base=28+len
        val ns=json.getJSONArray("nodes");val parents=IntArray(ns.length()){-1}
        for(i in parents.indices){val kids=ns.getJSONObject(i).optJSONArray("children")?:continue;for(j in 0 until kids.length())parents[kids.getInt(j)]=i}
        nodes=Array(ns.length()){i->val n=ns.getJSONObject(i)
            Node(n.optInt("mesh",-1),parents[i],arr(n,"translation",floatArrayOf(0f,0f,0f)),arr(n,"rotation",floatArrayOf(0f,0f,0f,1f)),arr(n,"scale",floatArrayOf(1f,1f,1f)),if(n.has("matrix"))arr(n,"matrix",FloatArray(16)) else null)}
        val meshes=json.getJSONArray("meshes");buffers=Array(meshes.length()){i->
            val b=MeshBuilder();val ps=meshes.getJSONObject(i).getJSONArray("primitives")
            for(j in 0 until ps.length()){
                val p=ps.getJSONObject(j);if(p.optInt("mode",4)!=4)continue
                val at=p.getJSONObject("attributes");val pos=read(at.getInt("POSITION"));val nr=at.optInt("NORMAL",-1).let{if(it>=0) read(it) else null}
                val tex=at.optInt("TEXCOORD_0",-1).let{if(it>=0) read(it) else null}
                val ci=at.optInt("COLOR_0",-1);val colors=if(ci>=0)read(ci) else null
                val channels=if(ci>=0 && accessor(ci).getString("type")=="VEC4")4 else 3
                val mi=p.optInt("material",-1);val material=if(mi>=0)json.optJSONArray("materials")?.optJSONObject(mi) else null
                val name=material?.optString("name")?.lowercase()?:""
                val pbr=material?.optJSONObject("pbrMetallicRoughness")
                val color=if(pbr!=null) arr(pbr,"baseColorFactor",floatArrayOf(1f,1f,1f,1f)) else floatArrayOf(1f,1f,1f,1f)
                val emissive=material?.optJSONArray("emissiveFactor")
                val em=emissive!=null && (0 until emissive.length()).any{emissive.getDouble(it)>.05}
                val m=when{em||material?.optJSONObject("extensions")?.has("KHR_materials_unlit")==true ->7
                    name.startsWith("stone")->0;name.startsWith("moss")->1;name.startsWith("metal")->2;name.startsWith("wood")->3;name.startsWith("cloth")->4;name.startsWith("leather")->10;name.startsWith("crystal")->5;else->6}
                val ix=if(p.has("indices"))read(p.getInt("indices")) else null;val count=ix?.size?:pos.size/3
                for(k in 0 until count){
                    val q=ix?.get(k)?.toInt()?:k;val o=q*3
                    val pp=V(pos[o],pos[o+1],pos[o+2]);val nn=if(nr==null)V(0f,1f,0f) else V(nr[o],nr[o+1],nr[o+2])
                    val c=Pig(color[0]*(colors?.get(q*channels)?:1f),color[1]*(colors?.get(q*channels+1)?:1f),color[2]*(colors?.get(q*channels+2)?:1f),m)
                    b.push(pp,nn,c,tex?.get(2*q)?:pp.x,tex?.get(2*q+1)?:pp.z)
                }
            }
            b.vertices()
        }
        batches=if(dynamic)Array(buffers.size){Batch(buffers[it])}else null
        val anim=json.optJSONArray("animations")
        if(anim!=null)for(i in 0 until anim.length()){
            val animation=anim.getJSONObject(i);val cs=animation.getJSONArray("channels");val samplers=animation.getJSONArray("samplers")
            val list=ArrayList<Track>();for(j in 0 until cs.length()){
                val channel=cs.getJSONObject(j);val target=channel.getJSONObject("target")
                val path=target.getString("path");if(path!="translation" && path!="scale" && path!="rotation")continue
                val sm=samplers.getJSONObject(channel.getInt("sampler"));if(sm.optString("interpolation","LINEAR")!="LINEAR")continue
                list.add(Track(target.getInt("node"),path,read(sm.getInt("input")),read(sm.getInt("output")),if(path=="rotation")4 else 3))
            };tracks[animation.optString("name")]=list
        }
    }
    private fun accessor(i:Int)=json.getJSONArray("accessors").getJSONObject(i)
    private fun read(index:Int):FloatArray{
        val a=accessor(index);val v=json.getJSONArray("bufferViews").getJSONObject(a.getInt("bufferView"))
        val c=when(a.getString("type")){"VEC4"->4;"VEC3"->3;"VEC2"->2;else->1}
        val type=a.getInt("componentType");val width=when(type){5120,5121->1;5122,5123->2;else->4};val stride=v.optInt("byteStride",width*c)
        val start=base+v.optInt("byteOffset",0)+a.optInt("byteOffset",0);val norm=a.optBoolean("normalized",false)
        return FloatArray(a.getInt("count")*c){i->val p=start+i/c*stride+i%c*width
            when(type){
                5126->bin.getFloat(p);5125->(bin.getInt(p).toLong() and 0xffffffffL).toFloat()
                5123->(bin.getShort(p).toInt() and 65535)/(if(norm)65535f else 1f)
                5121->(bin.get(p).toInt() and 255)/(if(norm)255f else 1f)
                5122->bin.getShort(p)/(if(norm)32767f else 1f)
                else->bin.get(p)/(if(norm)127f else 1f)
            }
        }
    }
    private fun pose(root:FloatArray,clip:String,time:Float){
        if(lastClip!=clip){for(n in nodes){n.restT.copyInto(n.t);n.restR.copyInto(n.r);n.restS.copyInto(n.s)};lastClip=clip}
        val list=tracks[clip]
        if(list!=null){
            val length=list.maxOfOrNull{it.times.last()}?:1f;val t=time%max(.001f,length)
            for(k in list){
                var i=0;while(i+1<k.times.size && k.times[i+1]<=t)i++
                val j=min(i+1,k.times.lastIndex);val f=if(j==i)0f else ((t-k.times[i])/(k.times[j]-k.times[i])).coerceIn(0f,1f)
                val n=nodes[k.node];val dst=when(k.path){"rotation"->n.r;"scale"->n.s;else->n.t}
                var sign=1f
                if(k.comps==4){var dot=0f;for(q in 0..3)dot+=k.values[i*4+q]*k.values[j*4+q];if(dot<0f)sign=-1f}
                var sum=0f
                for(q in 0 until k.comps){val a=k.values[i*k.comps+q];val v=a+(k.values[j*k.comps+q]*sign-a)*f;dst[q]=v;sum+=v*v}
                if(k.comps==4 && sum>0){val d=1f/sqrt(sum);for(q in 0..3)dst[q]*=d}
            }
        }
        fun compose(i:Int){
            val n=nodes[i];val m=n.local
            if(n.baseMatrix!=null)n.baseMatrix.copyInto(m) else{
                val x=n.r[0];val y=n.r[1];val z=n.r[2];val w=n.r[3]
                m[0]=(1-2*(y*y+z*z))*n.s[0];m[1]=2*(x*y+z*w)*n.s[0];m[2]=2*(x*z-y*w)*n.s[0];m[3]=0f
                m[4]=2*(x*y-z*w)*n.s[1];m[5]=(1-2*(x*x+z*z))*n.s[1];m[6]=2*(y*z+x*w)*n.s[1];m[7]=0f
                m[8]=2*(x*z+y*w)*n.s[2];m[9]=2*(y*z-x*w)*n.s[2];m[10]=(1-2*(x*x+y*y))*n.s[2];m[11]=0f
                m[12]=n.t[0];m[13]=n.t[1];m[14]=n.t[2];m[15]=1f
            }
            Matrix.multiplyMM(n.world,0,if(n.parent>=0)nodes[n.parent].world else root,0,m,0)
        }
        // Standard glTF can order a child before its parent.
        val done=BooleanArray(nodes.size)
        fun visit(i:Int){if(done[i])return;val p=nodes[i].parent;if(p>=0)visit(p);compose(i);done[i]=true}
        for(i in nodes.indices)visit(i)
    }
    fun animate(root:FloatArray,clip:String,time:Float){pose(root,clip,time)}
    fun render(draw:(FloatArray,Batch)->Unit){val bs=batches?:return;for(n in nodes)if(n.mesh>=0)draw(n.world,bs[n.mesh])}
    fun staticData():FloatArray{
        val id=FloatArray(16);Matrix.setIdentityM(id,0);pose(id,"",0f)
        val b=MeshBuilder()
        for(n in nodes){if(n.mesh<0)continue;val data=buffers[n.mesh];val m=n.world;val inv=FloatArray(16);Matrix.invertM(inv,0,m,0)
            var i=0;while(i<data.size){
                val x=data[i];val y=data[i+1];val z=data[i+2];val a=data[i+3];val e=data[i+4];val c=data[i+5]
                val p=V(m[0]*x+m[4]*y+m[8]*z+m[12],m[1]*x+m[5]*y+m[9]*z+m[13],m[2]*x+m[6]*y+m[10]*z+m[14])
                val normal=V(inv[0]*a+inv[1]*e+inv[2]*c,inv[4]*a+inv[5]*e+inv[6]*c,inv[8]*a+inv[9]*e+inv[10]*c).unit()
                b.push(p,normal,Pig(data[i+6],data[i+7],data[i+8],data[i+11].toInt()),data[i+9],data[i+10]);i+=12
            }
        };return b.vertices()
    }
    fun close(){batches?.forEach{it.close()}}
}
