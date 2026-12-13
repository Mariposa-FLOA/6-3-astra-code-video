#include <metal_stdlib>
using namespace metal;
struct Params {uint w,h; float t; uint frame; uint samples; float fps;};
constant float PI = 3.14159265, TAU = 6.2831853;
constant float3 bone=float3(.967,.947,.905), scarlet=float3(.988,.098,.045), ink=float3(.048,.042,.039);
float ss(float a,float b,float v){float q=saturate((v-a)/(b-a));return q*q*(3.-2.*q);}
float sq(float x){return x*x;}
float2 rot(float2 p,float t){float c=cos(t),s=sin(t);return float2(p.x*c-p.y*s,p.y*c+p.x*s);}
float hsh(float2 p){float3 a=fract(p.xyx*float3(.1031,.11369,.13787));a+=dot(a,a.yzx+19.19);return fract((a.x+a.y)*a.z);}
float noise2(float2 p){float2 i=floor(p),a=fract(p);a=a*a*(3.-2.*a);return mix(mix(hsh(i),hsh(i+float2(1,0)),a.x),mix(hsh(i+float2(0,1)),hsh(i+1.),a.x),a.y);}
float fbm(float2 p){float n=0;for(int i=0;i<5;i++){n+=noise2(p)*(.5f/(1<<i));p=rot(p*2.04f,.59f)+3.4f;}return n;}
float3 lens(float3 from,float3 at,float2 uv,float focal){float3 w=normalize(at-from),u=normalize(cross(w,float3(0,1,0))),v=cross(u,w);return normalize(w*focal+u*uv.x+v*uv.y);}
float2 uvWorld(float2 pix,constant Params &p){return (pix-.5f*float2(p.w,p.h))*float2(1,-1)/float(p.h);}
float3 sky(float2 uv){return bone*(1.018f-.129f*dot(uv,uv)+.042f*uv.y-.032f*uv.x);}
// A corolla of irregular overlapping petals. Each petal has a different
// opening delay, elevation, curled tip, striation and transmission.
float3 camellia(float2 uv,float time){
 float u=saturate((time+.1f)*1.025f);
 float open=ss(.03,.675,u);
 float macro=ss(.58,1.f,u);
 float turn=.93f-2.29f*u+1.27f*macro;
 float scale=.44f+.129f*sin(6.1f*u)+.38f*ss(.04,.32,u)*ss(.52,.16,u)+1.02f*macro;
 float2 axis=float2(-.25f+.49f*open,.123f*sin(6.f*u))*(1.f-macro);
 float2 point=rot((uv-axis)/scale,turn);
 float tilt=.49f+.48f*open;
 point.y/=tilt;
 float3 bg=float3(.022,.018,.023)+float3(.132,.022,.012)*exp(-2.55f*length(uv-float2(-.3f,.2f)));
 float3 base=bg;
 float high=-4.f,prev=-4.f,th=0.f,ax=0.f,leaf=0.f,ed=0.f,local=0.f,width=0.f;
 float rr=length(point);
 for(int i=0;i<41;i++){
  float j=float(i),age=j/40.f,h=hsh(float2(j,44)),b=hsh(float2(95,j)),rand=hsh(float2(j,2));
  float fan=ss(-.08f+.29f*age,.65f+.19f*age,u);
  float angle=j*2.3999632f+.43f*b+.32f*sin(3.f*u+age*4.f)+.45f*(1-fan);
  float R=(1.017f-.77f*age)*(.931f+.147f*b)*(.43f+.57f*fan);
  float2 q=rot(point,-angle);
  if(q.x<-.06f||q.x>R*1.16f||abs(q.y)>R*1.04f)continue;
  float x=q.x/R;
  float skew=.52f*(h-.48f)*x+.14f*sin(2.6f*x+6*age)*x;
  float y=q.y/R-skew;
  float w=(.46f+.25f*rand+.16f*age)*(1.-.21f*cos(4*x));
  float l=y/w;
  float fold=.051f*sin(7*l+4*b+5*u)+.024f*sin(16*l+23*h)+.009f*sin(33*l+3*b)+.003f*cos(69*l+j);
  float ellipse=sq((x-.494f-fold)*1.94f)+l*l*(1.23f-.46f*x);
  if(ellipse>1.031f)continue;
  float depth=.37f*age+R*((1-fan)*.84f*x+.24f*x+.29f*l*l+.14f*l+.44f*fold-.26f*ss(.72,1.03,x));
  if(depth<high){prev=max(prev,depth);continue;}
  prev=high;high=depth;
  th=angle;ax=x;leaf=age;ed=ellipse;local=l;width=R;
 }
 if(high>-3.f){
  float l=local,x=ax;
  float streak=noise2(float2(79*l+2.2f*sin(4*x+l*3),x*3.f+leaf*61.f));
  float veins=fbm(float2(l*32.f+sin(l*6.f+x*2.3f)*2.14f,x*2.6f+leaf*56.f));
  float g=sin(l*8.5f+leaf*71+x*.92f);
  float2 slope=rot(float2(.31f-.71f*ss(.61,.99,x),.71f*l+.22f+.23f*g+.15f*(veins-.5f)),th-turn);
  float3 n=normalize(float3(-slope.x,-slope.y-.4f*(1-open),.622f));
  float3 keyDir=normalize(float3(-.72,.56,.47));
  float lambert=saturate(dot(n,keyDir));
  float velvet=powr(1.f-saturate(n.z),2.35f);
  float shadow=.51f+.49f*ss(.0f,.174f,high-prev+.03f);
  float light=shadow*(.47f+.65f*lambert)*(.26f+.84f*ss(.04,.92,x));
  float3 red=mix(float3(.34,.006,.022),float3(1.18,.063,.027),.32f+.67f*light);
  base=red*(.55f+.67f*light)*(.841f+.11f*veins+.043f*streak+.034f*g);
  base+=float3(.32,.041,.032)*velvet;
  base+=float3(1.,.31,.172)*(.167f*ss(.87f,1.,ed)+.23f*ss(.992f,1.014f,ed))*ss(.15f,.97f,ax);
  base+=float3(.255,.047,.022)*powr(saturate(dot(n,normalize(float3(-.43,.35,.79)))),14.f)*ss(.32,.96,x);
  base*=.32f+.68f*ss(.06,.42,rr);
 }
 if(rr<.36f){
   for(int i=0;i<57;i++){
    float j=float(i),b=hsh(float2(67,j)),v=hsh(float2(72,j));
    float phi=2.39996f*j+.25f*v+.24f*u;
    float radius=(.076f+.149f*b)*(.66f+.34f*open);
    float2 q=rot(point,-phi);
    if(q.x<.023f||q.x>radius+.02f||abs(q.y)>.04f)continue;
    q.y-=.028f*sin(q.x*11+v)*q.x/radius;
    float limb=ss(.0036f,.0002f,abs(q.y))*ss(radius,.04,q.x)*ss(.04,.118,q.x);
    float head=ss(.0084f,.0053f,length((q-float2(radius,0))*float2(.68,1.17)));
    base=mix(base,float3(1.28,.61,.13)*(.65f+.48f*v),limb+.91f*head);
   }
   float r=.054f+.051f*macro;
   if(rr<r){
    float3 n=normalize(float3(point,sqrt(r*r-rr*rr)));
    base=float3(.65,.013,.004)*(.92f+.33f*n.y)+float3(.46,.03,.01)*ss(.22,-.92,n.y)+float3(.75,.41,.22)*powr(saturate(dot(n,normalize(float3(-.42,.58,.66)))),48.f);
   }
 }
 return base;
}

kernel void film(device float4* hdr[[buffer(0)]], constant Params &p[[buffer(1)]],uint2 k[[thread_position_in_grid]]){
 float3 acc=0;
 for(uint j=0;j<p.samples;j++){
  float offset=(float(j)+.5f)/float(p.samples)-.5f;
  float2 sub=float2(offset,fract(.5f+offset*1.618f)-.5f);
  float time=(p.t+offset*.5f/p.fps)*.48f-.08f;
  acc+=camellia(uvWorld(float2(k)+.5f+sub,p),time);
 }
 hdr[k.y*p.w+k.x]=float4(acc/float(p.samples),1);
}
kernel void finish(device const float4* hdr[[buffer(0)]],device uchar4* out[[buffer(1)]],constant Params &p[[buffer(2)]],uint2 k[[thread_position_in_grid]]){
 uint i=k.y*p.w+k.x;
 float3 c=hdr[i].xyz;
 c=min(c,.86f)+.14f*(1.f-exp(-max(c-.86f,0.f)/.14f));
 c+=.017f*(hsh(float2(k)+float(p.frame%97))-.5f);
 out[i]=uchar4(uchar3(saturate(c)*255.f+.5f),255);
}
