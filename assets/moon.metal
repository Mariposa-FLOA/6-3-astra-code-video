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
constant float fore[16]={.035,.26,.46,.62,.74,.85,.941,1.015,1.095,1.14,1.075,.85,.64,.42,.25,.04};
constant float hind[16]={.04,.39,.554,.65,.70,.734,.759,.76,.747,.716,.70,.67,.585,.42,.22,.03};
float curveWing(float v,bool large){
 float x=clamp(v*15.f,.0f,14.999f);int i=int(x); float u=fract(x);
 float a=large?fore[max(0,i-1)]:hind[max(0,i-1)],b=large?fore[i]:hind[i],c=large?fore[i+1]:hind[i+1],d=large?fore[min(i+2,15)]:hind[min(i+2,15)];
 return b+.5*u*((c-a)+u*((2.*a-5.*b+4.*c-d)+u*(3.*b-3.*c+d-a)));
}
float3 wing(float3 below,float2 p,float t,float lightAngle,bool large,float focus){
 p.y+=large?-.064:.032;
 float a=atan2(p.y,p.x);
 float v=large?(a+.405)/1.59:(a+1.585)/1.78;
 if(v<=0.||v>=1.)return below;
 float r=length(p);
 float f=v+(large?.033:-.028)*sin(4.*v+3.1*r)+.013*sin(7.*r-5.*v);
 float segment=f*(large?13.:11.);
 float curl=sin(TAU*segment);
 float edge=curveWing(v,large)*(.99+.012*cos(TAU*segment)+.003*sin(142.*a)+.0016*sin(421.*a));
 if(r>edge+.008)return below;
 float u=r/max(.01,edge);
 float noise=fbm(p*11.);
 float hair=noise2(float2(r*73.,a*710.));
 float uneven=(noise-.5)*.048+(hair-.5)*.025;
 float k=u+uneven;
 float vein=abs(fract(segment)-.5)*r;
 float branch=abs(fract(segment*2.+.36*sin(16.*r+v*7.))-.5)*r;
 float cell=ss(.0015,.018,vein);
 float outer=.826+.043*curl+.034*sin(3.*a);
 float light=.55+.45*sin(lightAngle+1.8*noise+5.*p.x+2.3*p.y+curl*.49);
 float shaft=ss(.11,.0,abs(sin(5.6*p.x-3.*p.y+lightAngle*.63+.8*noise)));
 float3 blue=mix(float3(.005,.018,.113),float3(.018,.167,1.12),light);
 blue+=float3(.055,.63,.73)*sq(light)*(.19+.86*noise);
 blue+=float3(.51,.74,.92)*shaft*.22;
 float3 edgeblack=float3(.016,.018,.026)+float3(.026,.025,.018)*noise;
 float3 color=mix(edgeblack,blue,ss(.008,.25,r)*ss(outer+.049,outer-.05,k));
 float apical=ss(.49,.65,v)*ss(.824,.72,v);
 float border=ss(.01,-.016,abs(k-.889-.028*curl)-(.019+.016*sin(37.*a)));
 float band=ss(.017,-.01,abs(k-.765+.17*apical-.033*curl)-(.024+.062*apical));
 float3 amber=mix(float3(.91,.263,.007),float3(1.41,.77,.123),light);
 color=mix(color,amber,(large?band:border)*ss(.13,.34,r));
 color=mix(color,amber*.89,border*.61*ss(.24,.48,v));
 color=mix(color,float3(.89,.93,.81),ss(.044,.023,abs(k-.827+.133*apical))*apical*ss(.25,.39,abs(sin(PI*segment))));
 color*=.25+.75*cell;
 color*=1.-.58*ss(.004,.001,branch)*ss(.48,.67,r);
 color+=float3(.14,.155,.17)*ss(.002,.0002,abs(vein-.006))*light;
 color*=.67+.49*hair;
 // Offset rows of cuticle scales, laid along the veins.
 float2 lattice=float2(r*229.+.31*sin(a*85.),a*365.+4.*sin(r*4.+v));
 lattice.y+=.5*fmod(floor(lattice.x),2.);
 float2 tile=fract(lattice)-.5;
 float grain=hsh(floor(lattice));
 float rim=ss(.47,.08,abs(tile.y))*ss(.5,.34,tile.x);
 color*=.57+.63*grain+.26*rim;
 color+=float3(.62,.81,1.)*ss(.935,1.,grain)*rim*(.095+.49*light);
 color+=float3(1.,.84,.45)*ss(.011,.0,edge-r)*(.12+.41*light);
 color*=ss(.004,.14,r)*.9+.1;
 float printMix=0.;
 float3 poster=mix(float3(.03,.056,.59),float3(1.,.54,.0),ss(.15,.26,color.g));
 poster*=.58+.42*sin((p.x+p.y)*1020.);
 color=mix(color,poster,printMix);
 return mix(below,color,ss(.004,-.002,r-edge));
}
float3 insect(float3 c,float2 uv,float t,float scale,float roll,float bank,float flap,float pitch){
 float2 pp=rot(uv,-roll)/scale;
 float side=pp.x<0.?-1.:1.;
 float ang=flap+side*bank;
 float s=max(.052,cos(ang));
 float z=abs(pp.x)/s;
 float y=pp.y+z*sin(ang)*pitch-.024*sin(t*4.+z*4.)*z;
 float2 p=float2(z,y);
 if(z<1.27&&abs(y)<1.12){
   c=wing(c,p,t,t*1.06+side*1.6+ang*2.,false,scale);
   c=wing(c,p,t,t*1.06+side*1.6+ang*2.,true,scale);
 }
 float2 b=float2(abs(pp.x),pp.y);
 float f=noise2(pp*float2(481.,168.));
 float e=length((b+float2(0,.056))*float2(1.,.146));
 float mask=ss(.041,.032,e-.008*f);
 float3 body=float3(.016,.02,.032)+float3(.127,.17,.24)*ss(.03,.003,abs(b.x-.023))*f;
 body+=float3(.19,.24,.3)*ss(.014,.003,abs(b.x-.028))*ss(.08,.01,abs(b.y-.1));
 c=mix(c,body,mask);
 if(b.y>.144&&b.y<.411){
  float m=(b.y-.144)/.267;
  c=mix(c,float3(.72,.63,.41),ss(.004,.0006,abs(b.x-(.014+.138*m*m+.032*m)))*ss(1.,.92,m));
 }
 return c;
}
typedef device const uchar* Atlas;
constant float3 warm=float3(1.17,.585,.142),amber=float3(1.36,.42,.028),iris=float3(.013,.22,.97),night=float3(.004,.007,.021);
float k3(float t){return powr(saturate(t),3.f);}
float attack(float t){return 1.-k3(1.-t);}
float impulse(float b,float hit,float width){return exp(-sq((b-hit)/width));}
float3 firmament(float2 p,float t){
 float2 z=p*2.+float2(t*.08,t*.016);
 float a=fbm(z+fbm(z*2.-t*.16));
 float b=fbm(z*2.2+a*3.2);
 float pulse=.5+.5*sin(t*1.69);
 float3 c=night+float3(.011,.081,.26)*ss(.21,.89,b)*(.28+1.1*a)*(.64+.27*pulse);
 c+=float3(.1,.052,.018)*ss(.55,.91,a);
 c+=float3(.012,.031,.095)*exp(-abs(p.y+.12+.39*p.x)*6.);
 return c*(1.21-.72*dot(p,p));
}
float3 moon(float3 bg,float2 p,float rad,float t,float phase,float heat,Atlas data){
 float2 q=p/rad;
 float r=length(q);
 float3 fog=mix(float3(.11,.34,.87),amber,heat);
 float3 c=bg+fog*(.35*exp(-abs(r-1.)*5.)+.62*exp(-abs(r-1.)*39.));
 if(r>1.002)return c;
 float3 n=float3(q,sqrt(max(0.,1.-r*r)));
 float2 uv=float2(fract(.5+atan2(n.x,n.z)/TAU+.014*t),.5-asin(clamp(n.y,-1.f,1.f))/PI);
 float l=.25+.72*fbm(uv*float2(18.,9.)+fbm(uv*8.))+.19*noise2(uv*351.);
 l=saturate((l-.33)*1.63);
 float detail=.83+.34*noise2(q*411.)+.084*(noise2(q*87.)-.5);
 float3 albedo=mix(float3(.07,.085,.119),float3(1.3,1.21,1.02),l*l)*detail;
 float lighting=dot(n,normalize(float3(sin(phase),.25,cos(phase))));
 float3 surf=albedo*(.04+1.15*ss(-.087,.21,lighting)*(.63+.38*max(0.f,lighting)));
 surf*=mix(float3(.83,.95,1.23),float3(1.21,.84,.37),heat);
 surf+=fog*(.026+.37*powr(1.-n.z,6.f));
 return mix(c,surf,ss(1.002,.998,r));
}
float3 shard(float3 c,float2 q,float b,float amount,float pace){
 for(int j=0;j<5;j++){
  float k=float(j);
  float scale=2.6+k*3.9;
  float2 x=q*scale+float2(14.*k+.17*b*(k+1.),.52*b*pace+5.*k);
  float2 id=floor(x);
  float a=hsh(id+3.1),f=hsh(id+23.64);
  if(a>.31)continue;
  float2 p=fract(x)-.5;
  p-=.23*sin(float2(13.,21.)*f+b*.41);
  p=rot(p,4.6*f+b*(f-.31));
  float sz=(.034+.14*f)*amount;
  float r=abs(p.x+.22*p.y)+abs(p.y)*.342;
  float w=ss(sz+.014,sz-.006,r);
  float3 mat=f<.28?warm:float3(.011,.023,.065);
  mat+=float3(.38,.5,1.)*ss(.12,.135,abs(p.x))*f;
  mat+=warm*1.7*ss(.011,.0,abs(sz-r))*ss(.52,.88,cos(f*14.+b*1.2));
  c=mix(c,mat,w*ss(.0,.46,amount)*.88);
 }
 return c;
}
float3 starGold(float2 p,float b){
 float a=atan2(p.y,p.x);
 float r=length(p);
 float u=a*(43./TAU)+.034*b;
 float f=hsh(float2(floor(u),0.));
 float fine=powr(abs(cos(PI*u)),164.f);
 float spikes=(fine*(.3+1.4*f))*ss(.12,.32,r)*ss(.42+.41*f,.22,r);
 float halo=(.44+.49*f)*ss(.0026,.0001,r*abs(fract(3.*u)-.5)*.047)*ss(.53,.25,r);
 return warm*(spikes+halo*.36);
}
float strip(float x,float w){return ss(w+.002,w-.002,abs(x));}
// Section through the pierced goldwork. x is arc length, y rises from rim.
float goldField(float x,float y,float variation){
 float k=abs(x);
 float A=.13+.34*variation;
 float f=abs(y-.108-.82*sq(.324-k)*2.8);
 float rim=max(abs(y-.04)-.036,k-.323);
 float band=max(abs(y-.123)-.054,k-.319);
 float stem=abs(x)-(.008+.007*cos(y*49.));
 float marquise=abs(k-.106*sin(PI*clamp((y-.126)/(.55+A),0.f,1.f)))-.026;

 float scroll=abs(k-.256+.168*powr(saturate((y-.138)/(.572+A)),.56f))-.024;
 float arc=abs(length((float2(k,y)-float2(.206,.307))*float2(1.,1.31))-.09)-.009;
 float lace=abs(k-.213+.019*sin(49.*y)+.14*ss(.14,.56,y))-.012;
 float v=min(rim,band);
 v=min(v,max(f-.017,abs(y-.24)-.13));
 v=min(v,max(min(stem,marquise),max(y-(.676+A),.115-y)));
 v=min(v,max(min(scroll,lace),max(y-(.451+.61*A),.14-y)));
 v=min(v,max(arc,.15-y));
 v=min(v,max(k*.94+abs(y-(.648+A))*.41-.044,.54-y));
 v=min(v,abs(y-.19)-.008);
 v=min(v,abs(y+.011)-.012);
 v=min(v,abs(y-.086)-.009);
 v=min(v,abs(y-.158)-.01);
 float tip=abs(k-.295)+abs(y-.292)*.32-.048;
 return min(v,tip);
}
float3 crown(float3 c,float2 q,float yaw,float pitch,float b,float opacity){
 // Camera ray crosses a flared cylinder twice, drawing rear fretwork before the near side.
 float2 d=rot(q,-pitch);
 float az=.188+.144*sin(.68*b);
 float3 ro=float3(0.,sin(az)*4.,cos(az)*4.);
 float3 rd=normalize(float3(d.x,d.y*cos(az)-4.*sin(az),-d.y*sin(az)-4.*cos(az)));
 float A=dot(rd.xz,rd.xz)-sq(.18*rd.y);
 float B=dot(ro.xz,rd.xz)-.18*rd.y*(1.+.18*ro.y);
 float C=dot(ro.xz,ro.xz)-sq(1.+.18*ro.y);
 float D=B*B-A*C;
 if(D<=0.)return c;
 for(int l=0;l<2;l++){
  float m=(-B+(l==0?1.:-1.)*sqrt(D))/A;
  float3 pt=ro+rd*m;
  float y=pt.y+.448;
  if(y<-.025||y>1.245)continue;
  float ang=atan2(pt.x,pt.z);
  float a=(ang+yaw)*10./TAU;
  float x=(fract(a+.5)-.5)*TAU/10.;
  float h=.5+.5*cos(floor(a+.5)*PI);
  float field=goldField(x,y,h);
  float gem=abs(x)*1.25+abs(y-.331)*.69-.124;
  float sapphire=abs(x)+abs(y-.115)*1.37-.055;
  float jewel=min(gem,sapphire);
  field=min(field,jewel-.013);
  if(field>.004)continue;
  float2 grad=float2(goldField(x+.001,y,h)-goldField(x-.001,y,h),goldField(x,y+.001,h)-goldField(x,y-.001,h))/.002;
  float r=ss(.017,.0,-field);
  float3 N=normalize(float3(sin(ang),-.18,cos(ang))+(float3(cos(ang),0.,-sin(ang))*grad.x+float3(0,1,0)*grad.y)*r*2.2);
  float3 v=reflect(rd,N);
  float s=sin(14.*v.x+3.*v.z+2.*b);
  float gr=noise2(float2(x,y)*362.);
  float beam=.48+.58*ss(.13,.38,s)+.67*ss(.81,.99,cos(v.y*11.+b))+.78*powr(saturate(v.y),4.f);
  float3 gold=float3(.618,.276,.038)*beam+float3(.68,.49,.19)*sq(beam)*.57;
  gold+=float3(.96,.94,.82)*(1.58*ss(.10,0.,abs(s-.51))+.75*ss(.05,.0,abs(v.y+.63)));
  gold+=warm*(.36+.92*max(0.f,cos(6.*a+b)))*ss(.004,0.,abs(field));
  gold*=.88+.27*gr;
  if(y<.18)gold*=.94+.24*cos(y*186.)+.37*strip(sin(x*164.),.34);
  if(jewel<0.){
   float2 offset=float2(x,y-(gem<sapphire?.331:.115));
   float cut=floor(atan2(offset.y,offset.x)*2.54);
   float shine=powr(.5+.5*sin(cut*42.+yaw*9.+y*25.),3.);
   gold=iris*(.18+shine*1.91)+float3(.18,.64,.98)*ss(.014,0.,abs(jewel))+.76*ss(.955,1.,shine);
  }
  c=mix(c,gold*(l==0?.14:1.),opacity*ss(.002,-.001,field));
 }
 return c;
}
float3 hall(float2 q,float t,float3 sky){
 float2 screen=q;
 float mirror=ss(-.235,-.245,q.y);
 float2 ripple=float2(.015,.006)*(noise2(q*float2(19,460)-t*.36)-.5);
 q.y=mix(q.y,-.48-q.y,mirror);
 q+=mirror*ripple;
 float dz=exp(.42*t)*.33;
 float d=abs(q.x);
 float3 c=sky*.27;
 for(int j=8;j>=0;j--){
  float z=(float(j)+1.-fract(dz))*.83+.02;
  float scale=1./z;
  float2 v=(q-float2(0,-.24))*z;
  float x=abs(v.x);
  if(x<.71&&v.y<1.06)continue;
  float r=length(float2(x,v.y-1.06));
  float ang=atan2(x,v.y-1.06);
  float a=v.y<1.06?x:r;
  float w=abs(a-.86);
  if(w<.136){
    float u=(a-.86)*7.3;
    float line=.5+.5*cos(79.*u);
    float cap=ss(.046,.0,abs(v.y-1.04))+ss(.13,.0,v.y);
    float light=exp(-sq((u+.64)*9.))+.43*exp(-sq((u+.26)*3.));
    float3 metal=float3(.012,.02,.051)+float3(.086,.115,.19)*(line*.54+.46)*ss(.86,-.64,u);
    metal+=warm*light*.68*(.6+.4*line);
    metal+=warm*cap*(.52+.32*sin(280.*v.y));
    if(v.y>1.06)metal+=warm*ss(.035,.0,abs(fract(ang*17.)-.5))*.45;
    c=mix(c,metal,ss(.02,.83,z));
  }
  float trim=abs(a-.714);
  c+=warm*ss(.005,.0001,trim)*ss(.1,.83,z);
  float2 L=float2(x-.677,v.y-.759);
  c+=warm*(.15*exp(-length(L)*15.)+2.*ss(.019,.013,abs(L.x))*ss(.051,.043,abs(L.y)))*ss(.12,.87,z);
 }
 return mix(c,c*float3(.58,.46,.41)+float3(.005,.008,.022),mirror);
}
// Golden moths. One thread owns one particle, then splats its folded wings into a depth-priority buffer.
kernel void flock(device atomic_uint* dst[[buffer(0)]],constant Params &p[[buffer(1)]],uint2 tid[[thread_position_in_grid]]){
 float b=p.t*98./60.;
 float2 id=float2(tid);
 float a=hsh(id+.125),j=hsh(id+12.51),r=hsh(id+52.1),h=hsh(id+33.7),m=hsh(id+3.5);
 float2 g=sqrt(-2.*log(.0001+.9999*h))*float2(cos(TAU*m),sin(TAU*m));
 float2 pos;
 float tilt=0.,size=0.,light=1.,alpha=1.;
 float phase=b*7.1+j*12.+3.*h;
 if(b<29.){
  float u=ss(25.+j*1.01,28.93,b);
  float phi=a*TAU+.42*b;
  float y=r*(.25+.57*sq(.5+.5*cos(a*TAU*10.)));
  float2 start=float2(sin(phi)*(1.+y*.26),y-.34-.16*cos(phi))*.36;
  float z=1.-u*.978;
  pos=mix(start,rot(start,b*.63+2.*j)+g*(.19+.18*h),u)/z;
  size=(.0012+.0028*sq(h)+.0026*r)*(1.+u)/z;
  tilt=phi+.5*sin(phase*.18);
  light=.69+.31*sin(2.*b+phi);
  alpha=ss(24.81,25.65,b)*ss(29.,28.18,b);
 }else if(b<33.){
  if(a>.182)return;
  float u=b-29.;
  float z=.12+fract(h-.147*u);
  float line=.26*sin(u*1.2+z*4.);
  pos=float2(g.x*.24+line,.084+.071*g.y-.178*z)/z;
  size=.005/z;
  tilt=.45*sin(2.*u+g.x);
  alpha=ss(29.,29.42,b)*ss(33.,32.58,b)*ss(.12,.24,z)*ss(1.12,.87,z);
 }else{
  float u=ss(40.55,44.77,b-.36*j);
  float side=step(.5,a)*2.-1.;
  float phi=TAU*r+b*.9;
  float curve=.46+.148*cos(3.*phi+b)+.16*g.x;
  float2 cloud=rot(float2(cos(phi)*curve*1.67,sin(phi)*curve*.77),.42*sin(b*.64));
  float norm=fmod(2.*a,1.);
  bool big=norm>.36;
  float f=big?(norm-.36)/.64:norm/.36;
  float ang=big?-.405+f*1.59:-1.585+f*1.78;
  float rr=curveWing(f,big)*sqrt(j);
  float2 end=float2(cos(ang)*rr*side,sin(ang)*rr+(big?.064:-.032));
  end.x*=cos(.48+.33*sin(b*3.75));
  end=rot(end,.35*sin(.92*b))*.495;
  pos=mix(cloud,end,u)+g*.007*u;
  size=.0031+.0051*powr(h,5.f)+.003*u;
  tilt=ang*side+.3*sin(b*4.+m*17.);
  alpha=ss(40.5,41.4,b)*ss(45.45,44.56,b);
  light=1.1;
 }
 if(alpha<.012||any(abs(pos)>float2(1.05,.61)))return;
 float2 dim=float2(p.w,p.h)*2;
 float2 center=dim*.5+pos*float2(1.,-1.)*dim.y;
 float radius=min(125.f,max(.97f,size*dim.y));
 int2 lo=max(int2(0),int2(center-radius*1.35-1)),hi=min(int2(dim)-1,int2(center+radius*1.35+1));
 float2 u=rot(float2(1,0),tilt),v=float2(-u.y,u.x);
 float opening=.24+.76*abs(cos(phase));
 float shine=.42+.58*sq(sin(phase+.72));
 for(int y=lo.y;y<=hi.y;y++)for(int x=lo.x;x<=hi.x;x++){
  float2 d=(float2(x,y)+.5-center)/radius;
  float X=abs(dot(d,u))/opening;
  float Y=dot(d,v)-.18*X*sin(phase);
  float k=1.-min(sq((X-.46)*2.05)+sq((Y+.61*X+.031)*3.07),sq((X-.292)*3.16)+sq((Y-.225-.14*X)*3.74));
  k=min(k,(1.056-X+Y*.27)*3.);
  k=max(k,1.-sq(X*21.)-sq(Y*3.));
  if(k<-.05)continue;
  float veins=.77+.23*sin(atan2(Y,X)*28.+4.*X);
  float val=saturate((.34+.58*k+.54*ss(.11,.0,abs(k-.18)))*shine*light*veins+.25*ss(.27,.36,abs(Y)));
  uint code=(uint(saturate(k*7.+.43)*alpha*65535.)<<16)|(uint((b<37.||j>.79)?1:0)<<8)|uint(val*255.);
  atomic_fetch_max_explicit(&dst[y*2*p.w+x],code,memory_order_relaxed);
 }
}
float3 swarmLayer(float3 c,device uint *src,uint2 k,constant Params&p){
 float b=p.t*98./60.;
 if(!((b>=24.8&&b<33.)||(b>=40.49&&b<45.51)))return c;
 float3 col=0;
 for(int j=0;j<2;j++)for(int i=0;i<2;i++){
  uint a=src[(2*k.y+j)*2*p.w+2*k.x+i];
  float v=float(a&255)/255.;
  float3 wing=(a&256)?float3(1.61,.88,.244)*v+float3(.15,.047,.002):float3(.114,.55,1.63)*v;
  col+=mix(c,wing,float(a>>16)/65535.);
 }
 return col*.25;
}
float3 sea(float2 q,float a,Atlas d){
 float t=a*.6122;
 float u=ss(0.,4.,a);
 float2 p=rot(q,.39*exp(-1.6*a)-.113*u);
 p.y+=.23;
 float dep=max(.001,-p.y);
 float z=.047/(dep+.062);
 float2 sea=float2(p.x*z*48.,z*37.+t*13.);
 float wave=noise2(sea*float2(.21,1.76))-.5+.42*(noise2(sea*float2(.57,3.88))-.5);
 float2 f=float2(p.x,abs(p.y))+(p.y<0.?float2(.09,.24)*wave*(.06+2.91*dep):float2(0));
 float3 c=firmament(f*1.64,t);
 float2 pt=f-float2(.19-.32*u,.243);
 float size=.205+.146*u;
 c=moon(c,pt,size,3.+a*.119,.32+.84*u,.38,d);
 float clouds=fbm(f*float2(3.,19.)+float2(.21*a,2.));
 c=mix(c,float3(.031,.056,.092)+float3(.37,.182,.05)*exp(-abs(f.x)*4.),ss(.42,.78,clouds)*ss(.32,.041,f.y));
 for(int i=0;i<4;i++){
  float k=float(i);
  float x=f.x*(4.+3.*k)+a*(.23+.12*k)+k*31.;
  float h=fbm(float2(x,57.+k));
  float ridge=(.083+.32*abs(f.x))*(.92-.16*k)*h*h;
  c=mix(c,float3(.019,.037,.073)*(.52+2.1*(3.-k)),ss(ridge+.001,ridge-.001,f.y));
 }
 if(p.y<0.){
  c*=float3(.41,.58,.81)*(.86+.42*wave);
  c+=warm*powr(saturate(.71+wave),7.)*exp(-abs(pt.x)*11.)*.81;
  c+=iris*ss(.31,.55,wave)*.38;
 }
 return c;
}
float3 crystal(float2 q,float a,float3 c){
 float u=ss(0.,4.,a);
 float2 v=rot(q,1.18*exp(-2.8*a)-.34*u);
 float r=length(v);
 float w=atan2(v.y,v.x);
 float3 bg=firmament(v,a);
 float3 x=bg;
 for(int i=6;i>=0;i--){
  float j=float(i)+1.-fract(a*1.18);
  float scale=.66/(j+.24);
  float angle=w+.19*j+.35*sin(a*2.11)-.39*a;
  float phi=fract(angle*12./TAU)-.5;
  float ra=scale*(1.+.62*abs(phi));
  float dist=r-ra;
  float ridge=abs(phi)*.62;
  float k=hsh(float2(floor(angle*12./TAU),i+floor(a*1.18)));
  float3 color=mix(iris,float3(.052,.91,1.18),ss(.12,.86,k));
  float light=.59+.4*sin(92.*phi+7.*a);
  float3 cone=color*(.12+.57*light)*ss(.27,.48,abs(phi));
  cone+=warm*ss(.015,.0,abs(dist)/scale)*2.;
  cone+=color*powr(saturate(sin(7.*angle+3.*a)),8.)*.81;
  x=mix(x,cone,ss(-.011,0.,dist)*ss(.22,.205,dist/scale)*ss(0.,.52,j));
  x+=color*.22*exp(-abs(dist)*181.);
 }
 return x+warm*.36*exp(-r*18.);
}
float3 molten(float2 q,float a,float3 c){
 float u=ss(0.,3.4,a);
 float2 v=rot(q,.83-.48*a);
 float2 p=v*(1.22-.76*u);
 float h=fbm(p*2.34-.17*a);
 float r=length(v);
 float s=p.x*2.3+p.y*2.8+1.7*h+.76*sin(4.*p.y-.8*a)+.74*a;
 float g=.5+.5*sin(s*5.31);
 float line=.5+.5*sin(s*96.);
 float3 metal=mix(float3(.018,.027,.049),float3(1.17,.563,.15),powr(g,2.9));
 metal+=bone*powr(g,18.)*.93+iris*.62*powr(1.-g,4.);
 return metal*(.79+.23*line)*(.99-.39*r)+c*.15;
}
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
float3 brass(float3 N,float3 V,float a){
 float3 R=reflect(V,N);
 float l=.36+.35*sin(R.z*10.+a)+.24*cos(15.*R.y+R.x*4.);
 float glint=powr(saturate(dot(R,normalize(float3(.63,.56,.4)))),18.f);
 float stripe=ss(.21,.02,abs(R.y-.32*R.x+.34));
 return warm*(.13+.97*max(l,0.))+float3(1.,.88,.63)*(1.27*stripe+2.17*glint)+iris*.31*ss(-.28,-.85,R.x);
}
float3 orrery(float3 c,float2 point,float a,float radius,float boost){
 float2 p=point/radius;
 float3 eye=float3(0,0,4.35),D=normalize(float3(p,-4.35));
 float z=100.;
 float m=length(p);
 if(m<.84)z=(4.35-sqrt(.84*.84-m*m));
 for(int i=0;i<6;i++){
  float j=float(i);
  float tilt=.92*cos(j*1.51+a*.74)+.37;
  float yaw=.37*a+1.02*j+.13*sin(1.38*a);
  float3 U=float3(cos(yaw),sin(yaw),0);
  float3 V=float3(-sin(yaw)*cos(tilt),cos(yaw)*cos(tilt),sin(tilt));
  float3 N=cross(U,V);
  float denom=dot(D,N);
  float t=-dot(eye,N)/denom;
  float r=1.04+.157*j;
  float phase=a*(.58+.13*j)+j*1.73;
  if(t>0.&&t<z){
   float3 hit=eye+t*D;
   float2 f=float2(dot(hit,U),dot(hit,V));
   float dist=length(f)-r,halfW=i%2==0?.064:.019;
   if(abs(dist)<halfW){
    float phi=atan2(f.y,f.x)+phase;
    float tick=ss(.07,.029,abs(fract(phi*180./TAU)-.5))*ss(-.038,.023,dist);
    float big=ss(.034,.012,abs(fract(phi*24./TAU)-.5));
    float h=dist/halfW;
    float3 n=normalize(N+normalize(hit)*h*ss(.39,1.,abs(h))*1.6);
    float3 mat=brass(n,D,a+j);
    mat*=.61+.3*cos(22.*h)+.08*cos(419.*phi);
    if(i%2==0&&abs(h)<.69)mat=mix(float3(.019,.023,.057),warm*1.35,max(tick,big));
    c=mat+warm*ss(.087,.0,abs(abs(h)-.91));
    z=t;
   }
  }
  float3 ball=r*(U*cos(phase)+V*sin(phase));
  float3 L=ball-eye;
  float dist0=dot(D,L);
  float size=.071+.067*float(i%3);
  float3 diff=dist0*D-L;
  float b=size*size-dot(diff,diff);
  if(b>0.&&dist0-sqrt(b)<z){
   z=dist0-sqrt(b);
   float3 n=(eye+z*D-ball)/size;
   float3 mat=brass(n,D,a);
   if(i%2==0)mat=iris*(.17+.94*sq(n.y))+.36*mat+bone*powr(saturate(dot(n,normalize(float3(-.4,.5,1.)))),46.f);
   c=mat;
  }
 }
 return c;
}
float3 ruins(float3 c,float2 q,float a){
 float u=ss(0.,4.,a);
 float2 p=rot(q,.39*exp(-1.6*a)-.113*u);
 p.y+=.23;
 bool reflected=p.y<0.;
 p.y=abs(p.y);
 float fly=a*1.69+.53*sq(a);
 float offset=.63*sin(fly*.42);
 for(int i=10;i>=0;i--){
  float id=floor(fly)+float(i);
  float z=id+1.-fly;
  float2 v=p*z;
  if(reflected)v.x+=.184*(noise2(p*float2(31,640)+a)-.5);
  float side=sign(v.x);
  float align=side*(1.85+.25*cos(id*4.12))+.63*sin(.42*(id+1.))-offset;
  float x=v.x-align;
  float y=v.y-.024;
  float seed=hsh(float2(id,side));
  float height=1.23+seed*2.54;
  x+=.066*sin(id+side)*y;
  float w=.126+.074*seed;
  if(abs(x)>.51||y<0.||y>height+.82)continue;
  if(y<.25||y>height-.184)w*=1.46+.12*cos(58.*y);
  if(y>height)w*=max(0.,1.-(y-height)*1.48);
  float dist=abs(x)-w;
  float gold=max(ss(.027,.005,abs(y-height+.29)),ss(.041,.014,abs(y-.27)));
  float facet=ss(.13,.09,abs(x/w+.59*side));
  float3 mat=night+.067*iris*(.55+.47*cos(x*127.));
  mat+=warm*(.32*facet+.89*gold+.26*ss(.018,.0,abs(dist)));
  if(y>height)mat=warm*(.29+.67*step(.0,x*side));
  float edge=ss(.006,-.006,dist);
  if(reflected)mat*=.53;
  c=mix(c,mat,edge*ss(9.,3.6,z)*ss(.15,.84,z));
  c+=warm*exp(-35.*length(float2(x,y-height-.63)))*.87;
 }
 return c;
}
float3 petal(float2 p,float a){
 float3 x=camellia(p,.095+.587*ss(-.22,2.76,a));
 float v=x.r;
 float3 base=float3(.01,.023,.063);
 float3 blue=mix(base,float3(.05,.25,1.18),ss(.119,.72,v))+.36*x.g;
 float3 gold=warm*(.049+1.17*ss(.128,.84,v))+bone*ss(.68,1.25,v);
 float radial=ss(.6,.12,length(p));
 return mix(blue,gold,ss(.02,.69,x.g+.54*radial+.23*sin(a*2.+p.y*7.)-.14));
}
float3 crystalRush(float3 c,float2 q,float t){
 float3 ray=normalize(float3(q,1.02));
 float dist=1e3;
 for(int i=0;i<4;i++){
  float z=float(i)+1.0-fract(t*1.71);
  float id=floor(t*1.71)+float(i);
  float2 v=rot(q,.61*id+t*.38);
  float angle=atan2(v.y,v.x);
  float sector=round(angle*10./TAU);
  v=rot(v,-sector*TAU/10.);
  float2 p=v*z-float2(.52+.13*cos(id+sector),0);
  float f=abs(p.x)*.48+abs(p.y);
  if(f<.078&&z<dist){
   float3 face=normalize(float3(sign(p.x)*.49,sign(p.y),1.7-f*15.));
   float cut=ss(.009,.001,abs(f-.064));
   float3 m=brass(face,ray,t)*.53+iris*(.59+.43*sin(p.x*34.+sector+t*4.));
   c=mix(c,m+warm*cut,ss(.078,.074,f)*ss(.07,.46,z));
   dist=z;
  }
 }
 return c;
}
float3 scene(float2 q,float b,Atlas d){
 float t=b*.612245;
 float3 c=firmament(q,t);
 float beat=exp(-7.*fract(b));
 float wingPhase=PI*b*1.42+.46*sin(b*2.);
 float flap=.59+.594*cos(wingPhase);

 if(b<5.){
   float r=ss(.31,3.12,b);
   float zoom=.467+3.15*exp(-1.77*b)+2.61*k3((b-4.)/.98);
   float2 p=rot(q,.39*(1.-r)-.086*b);
   float2 pt=p+float2(.53,.19)*(zoom-.467)*ss(3.22,.22,b)+float2(.72,.31)*k3((b-4.)/.98);
   float3 m=moon(c,p,.27+.174*r,t,.65+.95*r,.69,d);
   c=m+starGold(p,t)*ss(1.,2.,b);
   c=insect(c,pt,b,zoom,.064*sin(b),.154*sin(t*3.),flap*.71,.18);
   if(abs(b-1.)<.071||abs(b-4.)<.055)c=mix(bone,ink,ss(.09,.4,c.b));
   return c;
 }
 if(b<9.){
   float a=b-5.;
   float pull=attack(a/1.68);
   float zoom=2.21-1.77*pull+.078*sin(a*1.32)+2.46*k3((a-3.21)/.79);
   float roll=-.71*(1.-pull)+.174*sin(a*1.62)+.6*k3((a-3.3)/.7);
   float3 y=moon(c,q,.24+.19*pull,t,2.76,.04,d);
   c=mix(c,y,.91)+starGold(q,t)*ss(.32,1.57,a);
   c=crown(c,q/zoom,1.28*exp(-2.*a)+.45*sin(a*1.33),roll,b,1.);
   c=shard(c,q,t,.31,.7);
   return c;
 }
 if(b<13.){
   float u=b-9.;
   float zoom=1.38-.94*attack(u/1.77)+.13*cos(u*1.31);
   float2 p=rot(q,.49*cos(u*1.1)-.25*u);p+=float2(.28,-.139)*sin(u*1.57);
   p*=1.+.28*ss(1.,2.,u)-.51*k3(u-3.);
   c=moon(c,p,zoom,t,2.83-1.73*ss(.2,3.82,u),.88,d);
   float d0=abs(p.y-.044*sin(p.x*4.+b));
   c+=amber*(.45*exp(-d0*72.)+.54*exp(-d0*705.))*ss(1.39,2.86,u);
   c=orrery(c,p,u,zoom*1.17,1.);c=shard(c,p,b,.37,1.16);
   float s=ss(1.17,2.13,u);
   if(s>0.)c=insect(c,q-float2(.104*sin(b*2.),-.31*(1.-s)),t,.06+.25*k3((u-1.58)/2.42),.31*sin(b),.07,flap,.25);
   return c;
 }
 if(b<17.){
   float a=b-13.;
   float k=ss(0.,3.9,a);
   float2 uv=rot(q,-.3+.53*a);
   float3 back=mix(bone,iris*.19,ss(1.7,2.19,a))*(.881+.19*fbm(uv*4.));
   float3 m=moon(c,uv,.405,t,1.92-.84*k,.15,d);
   c=mix(back,m,ss(1.69,2.19,a));
   float dive=ss(1.4,2.88,a);
   float2 path=float2(-.42+.8*k,.12*sin(4.91*a))*(1.-dive);
   float size=.094+.251*ss(0.,1.47,a)+1.66*dive+.42*k3(a-3.);
   float2 uv1=uv-path+float2(.63,.25)*(size-.29)*dive;
   float3 wings=insect(c,uv1,t,size,-.11,.052,.21+.46*flap,.14);
   float l=dot(wings,float3(.23,.56,.21));
   float3 inked=mix(ink,bone,ss(.32,.38,l+.053*sin(624.*uv.x)));
   c=mix(inked,wings,ss(1.39,2.1,a));
   c=shard(c,uv,t,.56,1.);
   return c;
 }
 if(b<21.){
   float u=b-17.;
   float blink=exp(-4.*fract(b))*ss(0.,.12,fract(b));
   float z=.392+.21*exp(-1.84*u)+.11*blink;
   float spin=1.57*exp(-3.*u)-.27*ss(1.,2.45,u)+.38*ss(2.75,3.58,u);
   float2 p=rot(q,spin);
   float2 drift=float2(.29*sin(1.74*u)*sin(.785*u),.06*sin(3.4*u));
   c=hall(rot(q+drift*.43,.38*exp(-u*1.4)-.19*sin(1.94*u)),u*1.95,c);
   p+=drift;
   z+=.73*impulse(u,2.21,.30);
   p=rot(p,.58*impulse(u,2.21,.55));
   c+=starGold(p,t)*.32;
   c=crown(c,(p-float2(0,.064))/(z*.83),.61*exp(-2.*u)+.29*sin(2.57*u),.08*cos(b),b,1.);
   c=mix(c,crystalRush(c,q,u*.83+.21),.74*ss(1.69,.07,u)+.67*ss(3.2,3.99,u));
   if(fract(b)<.067&&b>=18.&&b<19.)c=mix(bone,ink,ss(.27,.34,c.g));
   return c;
 }
 if(b<25.){
   float a=b-21.;
   float2 u=rot(q,.39*sin(b*1.52)+.89*exp(-4.*a));
   float count=1.+2.*ss(.38,1.01,a)+ss(1.58,2.,a)-3.*ss(2.51,3.22,a);
   float2 h=float2(u.x*.5625,u.y)*count;
   float2 id=floor(h+.5);
   float2 v=(h-id)*float2(1.77777,1.);
   float3 obj=insect(float3(0.),v,t,.52+.13*beat+1.62*k3(a-3.),-.12+id.x*.21,.1,flap*.56,.3);
   float i=fmod(44.+id.x+2.*id.y+floor(a*2.),4.);
   float3 accent=i<1.?float3(.99,.63,.018):i<2.?float3(.058,.12,.95):i<3.?float3(1.,.1,.45):bone;
   float3 dye=i<1.?iris:i<2.?warm:i<3.?float3(.04,.84,.97):amber;
   float l=dot(obj,float3(.23,.48,.29));
   float pat=sin(702.*(q.x+q.y*.79)+.1*b);
   c=mix(accent,mix(ink,dye,ss(.19,.21,l+.091*pat)),ss(.001,.01,l));
   return mix(c,bone,ss(.62,.78,l+.13*pat));
 }
 if(b<29.){
   float a=b-25.;
   float2 uv=rot(q,-.9*exp(-2.1*a)+.14*sin(a*3.));
   c=hall(uv,a*1.31,c);
   float z=.376+.62*exp(-3.4*a);
   float3 king=crown(c,uv/z,.31*a,.03*cos(b),t,1.);
   float f=ss(.46,2.72,a);
   float m=fbm(float2(uv.x*8.,uv.y*7.+a*.6));
   return mix(king,c,ss(.0,.19,1.66*f+uv.y*.88-m));
 }
 if(b<33.){
   float a=b-29.;
   float u=ss(0.,4.,a);
   c=ruins(sea(q,a,d),q,a);
   float2 v=q-float2(-.37+.64*u,-.058+.105*sin(2.96*a));
   c=insect(c,v,t,.083+.032*sin(a*3.)+.51*k3((a-3.13)/.88),-.39+.76*u,.083,flap,.21);
   return c;
 }
 if(b<37.){
   float a=b-33.;
   float2 v=rot(q,.21*cos(a*1.45));
   c=crystal(v,a,c);
   float z=.114+.192*attack(a/2.)+.45*k3((a-3.)/.99);
   c=moon(c,v,z,t,2.82-1.87*ss(.46,3.7,a),.12,d);
   c=mix(c,crystalRush(c,v,a),.82*ss(3.82,.4,a));c=shard(c,v,t,.26,1.);
   return c;
 }
 if(b<41.){
   float a=b-37.;
   float u=ss(.0,3.23,a);
   float2 p=rot(q,.37*sin(1.57*a));
   float roll=.81*exp(-1.6*a)-.55*u;
   float2 pt=rot(p,roll);
   float3 m=molten(p,a,c);
   float z=.19+.73*attack(a*.67)-.82*k3((a-2.32)/1.68);
   float3 petals=petal(pt*z+float2(.184,-.03)*(1.-u),a);
   float3 obj=insect(float3(0.),pt,t,.031+.511*ss(1.28,3.34,a),-.26+.24*u,.052,.28+.41*cos(b*4.),.25);
   float mat=dot(obj,float3(.34,.42,.24));
   float3 gold=(m*1.26+warm*.33)*(.4+1.89*mat);
   float3 bg=mix(petals,night,ss(2.36,3.65,a));
   c=mix(bg,gold,ss(.002,.01,mat)*ss(1.37,2.12,a));
   c+=starGold(p,t)*.21*u;
   return mix(c,night,ss(3.49,4.,a));
 }
 if(b<45.){
   float a=b-41.;
   float u=ss(2.41,3.96,a);
   c=moon(c,q,.52-.178*u,t,3.12-u,.04,d)*.47;
   c=insect(c,q,t,.495,.35*sin(.92*b),0.,.48+.33*sin(b*3.75),0.);
   c*=.08+.92*ss(3.35,4.,a);
   return c;
 }
 float a=b-45.;
 float k=ss(.0,1.38,a);
 float2 v=q-float2(.0,-.042*k);
 float z=.291+.211*(1.-k);
 c=moon(c,v,.316+.21*(1.-k),t,1.37,.23,d);
 c+=starGold(v,b*.181)*.72;
 c=insect(c,v,t,z,-.29+.38*k,.081,.33+.28*cos(wingPhase),.18);
 c=crown(c,(v-float2(.0,.285))/(.154+.061*(1.-k)),.092*sin(a*1.58),.069,b,ss(.29,1.23,a));
 return c;
}
float3 eclipse(float2 q,float b,Atlas d){
 for(int k=0;k<6;k++){
  float beat=9.+4.*k;
  float x=b-beat;
  if(abs(x)>.283)continue;
  float a=ss(-.283,.283,x);
  float2 p=rot(q,(a-.5)*.69);
  float j=p.x+.35*p.y+.12*sin(12.*p.y+b*2.)+2.69*(a-.5);
  float2 va=rot(q,.63*a)*(1.-.62*a);
  float2 vb=rot(q,-.43*(1.-a))*(1.+.37*(1.-a));
  float3 A=scene(va,min(b,beat-.0002),d);
  float3 B=scene(vb,max(b,beat+.0002),d);
  return mix(A,B,ss(-.081,.081,j))+warm*.38*exp(-21.*abs(j));
 }
 return scene(q,b,d);
}
float3 sampleFrame(device float4* im,float2 p,constant Params &s){
 float2 a=p*float2(s.h,-float(s.h))+.5*float2(s.w,s.h)-.5;
 float2 m=float2(s.w-1,s.h-1);
 a=m-abs(fmod(abs(a),m*2.f)-m);
 a=min(a,m-.001);
 uint2 id=uint2(a);float2 r=fract(a);uint i=id.x+s.w*id.y;
 return mix(mix(im[i].xyz,im[i+1].xyz,r.x),mix(im[i+s.w].xyz,im[i+s.w+1].xyz,r.x),r.y);
}
float3 vjPass(device float4 *im,float2 q,float b,constant Params &s,float3 clean,device const float4 *cues){
 float4 cue=cues[s.frame];
 float t=s.t;
 float bass=cue.y,down=cue.x,snap=cue.z;
 float gain=ss(11.7,13.,b)*ss(45.48,44.79,b);
 float u=length(q);
 float gate=ss(16.4,16.95,b)*ss(41.6,40.95,b);
 float twist=cue.w*(.084+.079*gate);
 float kick=bass*(.126+.168*gain)+down*.068;
 float2 st=rot(q,twist);
 float wave=sin(17.*u-14.*t)*.051*bass*gate;
 st*=1.-kick+wave+.14*cue.w*saturate(u);
 st+=float2(.026*sin(95.*t),.037*cos(73.*t))*(snap+.5*bass)*gain;
 // A closing iris of mirror facets with a clear central image
 float facets=(ss(17.56,18.05,b)*ss(19.82,19.24,b)+ss(32.76,33.5,b)*ss(36.88,36.34,b)+ss(37.62,38.19,b)*ss(39.33,38.73,b));
 float2 pos=st;
 if(facets>0.){
   float n=b<21.?6.:b<37.?9.:5.;
   float sector=TAU/n;
   float a=atan2(st.y,st.x)+.44*b;
   float slice=abs(fract(a/sector+.5)-.5)*sector;
   float2 w=rot(float2(length(st),0.),slice-.61*b+.36*cue.w);
   float2 z=w*(1.02-.33*facets);
   z.x-=.157*facets;
   float f=ss(.34-.14*snap,.58-.18*snap,u)*facets;
   float3 pattern=sampleFrame(im,z,s);
   clean=mix(clean,pattern,f);
 }
 float3 col=sampleFrame(im,pos,s);
 if(facets>0.)col=mix(col,clean,facets*ss(.26,.54,u));
 if(snap>.018){
   float lane=floor((q.y+.5+.23*q.x)*9.);
   float h=hsh(float2(lane,floor(b*3.)));
   float2 tape=pos+float2((h-.5)*.38*snap,.0);
   float3 cut=sampleFrame(im,tape,s);
   col=mix(col,cut,ss(.45,.67,h)*ss(.04,.33,snap));
   col.r=mix(col.r,sampleFrame(im,pos+float2(.027*snap,0),s).r,.6);
   col.b=mix(col.b,sampleFrame(im,pos-float2(.032*snap,0),s).b,.6);
 }
 // Double exposure on the downbeat, corona expands outward with the bass envelope.
 float strength=ss(.04,.7,down)*gain;
 float ray=ss(.129,.0,abs(u-(.82-.69*down)));
 float3 ghost=sampleFrame(im,st*(.91-.23*down),s);
 col+=ghost*(.32*strength+.12*snap)*float3(.66,.71,1.19);
 col+=float3(.21,.47,1.)*ray*strength*.36;
 float shaped=.5+.5*cos(198.*u-190.*t);
 col+=col*(.23*bass+.083*snap*shaped);
 // Negative ink cutouts appear on a few syncopated strikes, not every frame.
 if((b>13.&&b<16.)||(b>21.&&b<25.)){
   float l=dot(col,float3(.24,.63,.13));
   float3 duo=mix(iris*.5,warm,ss(.19,.35,l));
   col=mix(col,duo,ss(.12,.58,snap)*.73);
 }
 return mix(col,clean,ss(45.06,45.75,b));
}

// A printing plate is cut into blocks. Each facade takes its colour from the raised sheet.
float3 buildings(float2 uv,float t,float neon){
 float u=saturate(t/5.7f),drop=ss(.24,.74,u);
 float z=u*15.+17.*drop;
 float az=.65*(1.-drop)+.12*sin(u*7.);
 float3 eye=float3(-.7*(1.-drop),mix(13.,1.65,drop)+3.2*ss(.85,1,u),z);
 float3 focus=float3(.0,.63+3.*ss(.54,.94,u),z+2.2+3.*drop);
 float2 q=rot(uv,az-.54*ss(.77,1.,u));
 float3 dir=lens(eye,focus,q,.81+.18*sin(u*5.));
 dir+=float3(.00001);
 float2 cell=floor(eye.xz);
 float2 delta=sign(dir.xz),gap=abs(1./dir.xz);
 float2 lim=(cell+.5+.5*delta-eye.xz)/dir.xz;
 float3 pos=0,normal=0,bsize=0;
 float d=dir.y<-.0001?min(75.f,-eye.y/dir.y):75.f;
 float2 id=0;
 bool hit=false;
 for(int i=0;i<64;i++){
   float v=hsh(cell+.97),k=hsh(cell+4.37);
   float col=abs(cell.x+.5);
   float rise=ss(.05,1.71,t-abs(cell.y-z)*.065+v*.42f);
   float hh=col<1.?0.01:mix(.07,.73+v*v*6.2+.31*cos(cell.y*2.),rise);
   if(col>3.)hh*=1.68;
   float3 sz=float3(.32+k*.154,hh*.5,.35+.128*v);
   float3 center=float3(cell.x+.5,sz.y,cell.y+.5);
   float3 A=(center-sz-eye)/dir,B=(center+sz-eye)/dir;
   float3 L=min(A,B),H=max(A,B);
   float firstHit=max(L.x,max(L.y,L.z)),lastHit=min(H.x,min(H.y,H.z));
   if(col>=1.&&firstHit>0.&&firstHit<lastHit&&firstHit<d){
    d=firstHit;pos=eye+dir*d-center;normal=-sign(dir)*step(float3(firstHit),L);id=cell;bsize=sz;hit=true;break;
   }
   if(min(lim.x,lim.y)>d)break;
   if(lim.x<lim.y){cell.x+=delta.x;lim.x+=gap.x;}else{cell.y+=delta.y;lim.y+=gap.y;}
 }
 float3 fog=mix(float3(1.17,.50,.028),float3(.042,.077,.198)+float3(.99,.451,.026)*powr(saturate(dir.z),22.f),neon);
 float3 c=fog;
 float3 pt=eye+dir*d;
 if(hit){
   bool roof=normal.y>.5;
   float2 loc=roof?pos.xz:float2(abs(normal.x)>.5?pos.z:pos.x,pos.y);
   float2 wh=roof?bsize.xz:float2(abs(normal.x)>.5?bsize.z:bsize.x,bsize.y);
   float2 edge=wh-abs(loc);
   float e=min(edge.x,edge.y);
   float mat=hsh(id+58.2);
   float3 base=mat<.14?float3(.013,.021,.085):(mat<.41?bone:(mat<.88?float3(.026,.193,1.16):amber));
   if(abs(id.x+.5)<1.)base=amber;
   float3 n=normal;
   float ambient=.26+.66*ss(0.,3.1,pt.y);
   float shade=(.37+.54*max(0.f,dot(n,normalize(float3(.78,1.,-.37))))-.12*n.z)*ambient;
   if(roof)shade=.81+.12*mat;
   c=base*(.08+1.19*shade);
   float2 tiles=loc*float2(12,9);
   float2 tile=abs(fract(tiles)-.5);
   float windows=ss(.41,.33,tile.x)*ss(.39,.24,tile.y);
   float light=hsh(floor(tiles)+id*14.09);
   float3 glow=mix(float3(.065,.5,1.32),float3(1.35,.576,.018),step(.53,mat));
   float3 night=float3(.014,.019,.062)+.08*glow*(.57+.38*normal.x);
   if(!roof){
    c*=1.-windows*(.28+.47*light)*ss(.07,.12,edge.x)*ss(.06,.15,edge.y);
    c*=1.-.48*ss(.406,.5,tile.x);
    c*=.59+.41*ss(.006,.029,abs(edge.y-.065));
    night+=glow*(.13+.91*step(.59,light))*windows*(.55+.45*cos(6.*loc.y+id.x*8.));
    if(mat>.72)night+=glow*.77*ss(.04,.013,abs(edge.x-.097));
    if(mat<.25)night+=glow*ss(.019,.004,abs(fract((pt.y-t*.19)*.98)-.49));
   }else{
    c*=.69+.31*ss(.012,.022,abs(e-.045));
    c*=.89+.11*ss(.35,.48,abs(fract(loc.x*8)-.5));
    night+=glow*.91*ss(.04,.009,abs(e-.04));
   }
   c+=ss(.008,.001,e)*.136;
   c=mix(c,night,neon);
 }else if(d<74.9){
   float len=pt.z-z;
   float phase=pt.x+.015*sin(pt.z*3.+t*8.);
   float lane=abs(phase);
   float slope=cos(.87*pt.z+3.46*t+pt.x*9.)+.31*sin(6.*pt.z+21.*t);
   float red=.69+.155*slope+.085*cos(phase*34.+t*3.);
   c=mix(float3(1.26*red,.53*red,.012),float3(.009,.017,.043),neon);
   for(int j=0;j<9;j++){
    float axis=(float(j)-4.)*.202+.054*cos(.23*pt.z+1.7*t+float(j));
    float x=abs(phase-axis);
    float v=ss(.94,.35,abs(sin(.18*pt.z-5.*t+.38*j)));
    float3 l=mix(float3(1.2,.52,.016),float3(1.13,.85,.32),step(2.7,float(j))*(1.-neon));
    c+=l*(.08+.89*v)*(.8*exp(-x*114.f)+.14*exp(-x*28.f));
   }
   c*=.37+.63*ss(1.,.78,lane);
   c+=ss(.037,.005,abs(lane-.947))*.65;
   c+=neon*.32*noise2(float2(28.*pt.x,.86*pt.z+t))*float3(.21,.19,.62);
 }
 c=mix(c,fog,1.-exp(-.0016*sq(max(0.f,d-4.f))));
 return c*(1.-.089*dot(uv,uv));
}
float3 panels(float2 q,float a){
 float u=ss(0.,2.23,a);
 float2 p=rot(q,-.24+1.14*u+.091*sin(6.28*a));
 float2 axis=abs(p);
 float dist=.61/max(.001,max(axis.x*.7,axis.y));
 float2 local=p*dist;
 bool side=axis.x*.7>axis.y;
 float2 wall=float2(side?local.y:local.x,dist+2.8*a+.85*u);
 float2 xy=wall*float2(3.,1.51);
 float2 id=floor(xy);
 float2 f=fract(xy)-.5;
 float seed=hsh(id+31.1);
 float line=ss(.489,.461,max(abs(f.x),abs(f.y)));
 float light=.36+.64*ss(.05,.84,sin(a*5.-dist*1.7+seed*4.));
 float3 hue=seed>.64?warm:seed>.37?iris:float3(.85,.044,.48);
 float l=ss(.09,.028,abs(abs(f.x)+abs(f.y)-.35));
 float checker=ss(.91,.98,cos(43.98*f.y));
 float3 c=hue*line*(.22+.38*l+.71*checker+.31*sin(11.*f.x+dist))*light;
 c+=hue*ss(.031,.0,abs(.48-abs(f.x)))*1.26;
 c+=bone*ss(.023,.002,abs(.472-abs(f.y)))*.91;
 c=mix(c,night,ss(3.,12.,dist));
 float sz=.11+.22*u+.54*k3(a-1.31);
 return insect(c,p,a,sz,.4*u,.076,.54+.44*sin(5.6*a),.17);
}
float3 blades(float2 q,float a){
 float u=ss(0.,2.5,a);
 float2 p=rot(q,1.03*u-.16);
 float3 c=float3(.009,.008,.039);
 float y=p.y+.155;
 float mir=ss(.001,-.003,y);
 float2 k=float2(p.x,abs(y)-.155);
 k.x+=mir*.021*noise2(q*float2(17.,677.));
 for(int j=0;j<16;j++){
   float id=float(j)+1.-fract(a*2.13);
   float z=.32*id+.088;
   float2 v=k*z;
   float speed=a*1.62+floor(a*2.13)*.21;
   float phase=.79*sin(.53*id+speed)+.41*cos(speed+id*.18);
   float2 w=rot(v,phase);
   float x=abs(w.x)-.396;
   float r=max(abs(x)-.037,abs(w.y)-.59);
   float3 hue=(j%3==0)?float3(1.4,.56,.04):float3(.047,.34,1.25);
   float shine=.34+.66*ss(-.4,.92,cos(2.*a+id*2.6));
   c+=hue*(.25*exp(-24.*abs(r))+1.59*ss(.009,.001,abs(r))+.49*ss(.0,-.023,r))*shine;
   c+=hue*exp(-101.*abs(w.y+.53))*.26;
 }
 c*=1.-.66*mir;
 float r=.23+.146*sin(PI*u)+.65*k3(a-1.39);
 float3 obj=insect(float3(0.),q,a,r,.85-.62*u,.06,.52+.49*sin(a*5.68),.09);
 float m=dot(obj,float3(.3,.58,.12));
 return mix(c,warm*(.13+1.89*m)+.14*iris,ss(.009,.044,m));
}
float3 stage(float2 q,float b,Atlas data){
 if(b>=14.66&&b<17.15){
  float a=b-14.66;
  float u=ss(0.,2.49,a);
  float2 p=rot(q,.52*(1.-u)-.29*sin(u*PI));
  float3 city=buildings(p,1.58+3.42*u,1.);
  float2 v=q-float2(.21*sin(a*2.6),.076*cos(2.14*a));
  city=insect(city,v,b,.081+.131*u+.66*k3(a-1.49),.53*sin(2.41*a),.04,.51+.4*sin(a*7.),.14);
  if(a<.43){
   float reveal=ss(.0,.43,a);
   float w=length(q*float2(.82,1.))-.14*city.b;
   return mix(eclipse(q,b,data),city,ss(w+.04,w-.032,1.45*reveal-.22));
  }
  if(a>2.06)return mix(city,eclipse(q,b,data),ss(2.06,2.49,a+.098*q.x));
  return city;
 }
 if(b>=22.82&&b<25.25){
   float a=b-22.82;
   float3 c=panels(q,a);
   if(a<.51)return mix(eclipse(q,b,data),c,ss(-.05,.07,a*4.4-1.12+max(abs(q.x),abs(q.y))));
   if(a>1.95)return mix(c,eclipse(q,b,data),ss(1.95,2.43,a-.16*q.x));
   return c;
 }
 if(b>=34.63&&b<37.19){
  float a=b-34.63;
  float3 c=blades(q,a);
  if(a<.45)return mix(eclipse(q,b,data),c,ss(-.06,.06,3.4*a-.23-length(q)));
  if(a>2.09)return mix(c,eclipse(q,b,data),ss(2.09,2.56,a-.12*q.y));
  return c;
 }
 return eclipse(q,b,data);
}

kernel void film(device float4 *hdr[[buffer(0)]],constant Params &p[[buffer(1)]],device const uchar *data[[buffer(3)]],device uint *moths[[buffer(4)]],uint2 k[[thread_position_in_grid]]){
 float2 q=uvWorld(float2(k)+.5,p);
 float3 c=0;
 for(uint j=0;j<p.samples;j++){
   float u=(j+.5)/float(p.samples);
   float b=(p.t+.44*u/p.fps)*98./60.;
   float segment=fract(b);
   float drive=ss(11.96,13.,b)*ss(44.1,41.,b);
   b+=drive*.072*sin(TAU*segment);
   float f=impulse(b,5.,.104)+impulse(b,9.,.09)+impulse(b,17.,.071)+impulse(b,25.,.076)+impulse(b,29.,.118)+impulse(b,33.,.073)+impulse(b,37.,.092)+impulse(b,45.,.084);
   float2 uv=q+float2(u-.5,fract(u*1.618)-.5)/p.h;
   uv*=1.-f*.19*u;
   float3 color=stage(uv,b,data);
   c+=color+float3(.68,.523,.34)*f;
 }
 hdr[k.y*p.w+k.x]=float4(swarmLayer(c/p.samples,moths,k,p),1.);
}
kernel void finish(device float4 *hdr[[buffer(0)]],device uchar4 *out[[buffer(1)]],constant Params&p[[buffer(2)]],device const uchar *data[[buffer(3)]],device uint *moths[[buffer(4)]],uint2 k[[thread_position_in_grid]]){
 uint i=k.y*p.w+k.x;
 float2 pt=(float2(k)+.5f)*(1920.f/p.w);
 float2 q=uvWorld(float2(k),p);
 float b=p.t*98./60.;
 float3 c=vjPass(hdr,q,b,p,hdr[i].xyz,(device const float4*)data);
 float h=hsh(float2(k)+p.t*14.);
 float3 glow=0;
 float2 dir=rot(float2(1,0),TAU*h);
 float pulse=0.;
 for(int j=1;j<=45;j+=4)pulse+=impulse(b,float(j),.18);
 for(int j=0;j<17;j++){
  float2 o=dir*.054*sq((j+h)/17.)+.17*pulse*q*(j/17.);
  int2 coord=clamp(int2(k)+int2(o*p.h),int2(0),int2(p.w-1,p.h-1));
  float3 z=hdr[coord.x+coord.y*p.w].xyz;
  glow+=max(z-.68,0.);
  c=mix(c,z,.036*pulse);
  dir=rot(dir,2.39996);
 }
 c+=.59*glow/17.;
 c*=1.-.459*dot(q,q);
 c=mix(c,.823+.177*(1-exp(-max(0.f,c-.823)*5.65)),step(.823,c));
 c+=.053*(h+hsh(float2(k.yx)+18.)-1.);
 c*=ss(49.,48.65,b)*ss(0.,.083,b);
 out[i]=uchar4(uchar3(255*saturate(c)+.5),255);
}
