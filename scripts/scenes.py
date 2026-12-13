"""Additional camera, typography and material studies."""
from math import sin,cos,exp,tau,pi
from PIL import ImageColor
GLYPHS=dict(zip("AGISTRNOE",[
"01110 10001 10001 11111 10001 10001 10001",
"01111 10000 10000 10111 10001 10001 01111",
"11111 00100 00100 00100 00100 00100 11111",
"01111 10000 10000 01110 00001 00001 11110",
"11111 00100 00100 00100 00100 00100 00100",
"11110 10001 10001 11110 10100 10010 10001",
"10001 11001 11001 10101 10011 10011 10001",
"01110 10001 10001 10001 10001 10001 01110",
"11111 10000 10000 11110 10000 10000 11111"]))
def draw(scene,u,W,H,d,palette,rng):
 paper,ink,accent=palette
 def mix(a,b,t):
  return tuple(round(i+(j-i)*t) for i,j in zip(ImageColor.getrgb(a),ImageColor.getrgb(b)))
 def rect(x,y,w,h,c):
  d.rectangle((int(x),int(y),int(x+w),int(y+h)),c)
 def circle(x,y,r,c):
  d.ellipse((x-r,y-r,x+r,y+r),fill=c)
 def lettering(word,x,y,z,c,slant=0):
  for j,ch in enumerate(word):
   for row,bits in enumerate(GLYPHS[ch].split()):
    for k,bit in enumerate(bits):
     if bit=='1':rect(x+(6*j+k+(6-row)*slant)*z,y+row*z,z,z,c)
 def smooth(x):
  x=min(1,max(0,x))
  return x*x*(3-2*x)
 m=min(W,H)
 if scene in ('mist','river','moon'):
  t={'mist':0,'river':1,'moon':2}[scene]+u
  for j in range(100):
   rect(0,H*j/100,W,H/100+1,mix(paper,ink,.03+.14*(1-j/100)))
  sun=W*(.74-.16*t)
  circle(sun,H*(.32+.045*cos(t*2)),m*.105,accent)
  for j in range(8):
   r=(j+1)/8
   start=H*(.37+.51*r)
   shift=t*(.14+1.15*r*r)
   pts=[]
   for x in range(-2,W+6,max(2,W//600)):
    a=(x-W*.5)/H+shift
    h=sum((.11,.05,.022,.009,.004,.002)[i]*sin(a*(5.4*2.27**i)+j*13+i*19) for i in range(6))
    pts.append((x,start+H*h))
   d.polygon(pts+[(W,H),(0,H)],mix(paper,ink,.15+.81*r**1.7))
   for i in range(1,17):
    d.line([(x,y+i*H*.004) for x,y in pts],mix(paper,ink,.15+.81*r**1.7-.03),max(1,H//1400))
  for i in range(13):
   x=W*(.97-t*.31)+m*rng.uniform(-.16,.16)
   y=H*(.31+.06*sin(t*2))+m*rng.uniform(-.05,.05)
   b=m*(.004+.004*rng.random())
   d.line([(x-b,y+b*sin(24*t+i)),(x,y),(x+b,y+b*sin(24*t+i))],ink,max(1,int(m*.0025)))
  return
 rect(0,0,W,H,ink)
 if scene in ('trace','signal','cutoff'):
  t={'trace':0,'signal':1,'cutoff':2}[scene]+u
  z=m*.042
  for i in range(-24,25):
   col=mix(ink,paper,.14)
   x=W/2+z*2*i;y=H/2+z*2*i
   d.line([(x,0),(x,H)],col,1);d.line([(0,y),(W,y)],col,1)
  close=1-smooth((t-2.57)/.38)
  for j in range(25):
   pts=[]
   for k in range(340):
    a=k*tau/339
    x=.35*sin(3*a+t*3+j*.014)
    y=.32*sin(2*a+t*4+j*.035)
    pts.append((W/2+x*m,H/2+y*m*close))
   d.line(pts,mix(ink,paper,.20+.8*j/24),max(1,int(m*.0022)))
  if t>1:
   h=m*.24*close
   rect(.5*W-.31*m,.5*H-h*.5,.62*m,h,ink)
   if close>.9:
    k=min(3,int((t-1)*6))
    lettering('AGI'[:k],.5*W-8.5*m*.026,.5*H-m*.091,m*.026,accent)
  for y in range(0,H,max(4,H//150)):d.line([(0,y),(W,y)],ink,1)
  if t>2.6:
   s=1-smooth((t-2.6)/.4)
   for y in (0,H*(1+s)/2):rect(0,y,W,H*(1-s)/2,ink)
  return
 if scene not in ('press','vinyl','type'):raise ValueError(scene)
 t={'press':0,'vinyl':1,'type':2}[scene]+u
 if scene!='vinyl':rect(0,0,W,H,accent if t<1 else paper)
 x=W*(.53+.2*cos(t*3));y=H*(.52+.1*sin(6*t));r=m*(.47+.145*sin(t*5))
 circle(x,y,r,ink)
 for j in range(56):
  b=r*(.37+j*.011)
  a=t*287+30*sin(j*.035+t*4)
  for o in (0,180):
   d.arc((x-b,y-b,x+b,y+b),a+o,a+o+63,mix(ink,paper,.32+j%4*.1),width=max(1,int(m*.0017)))
 circle(x,y,r*.34,accent);circle(x,y,r*.034,paper)
 text='STEREO' if scene=='vinyl' else 'NOISE'
 s=min(W/(len(text)*6+4),H*.076)*(.84+.16*smooth(u*4))
 for i,ch in enumerate(text):
  yy=H*.5-s*3.5+H*(1-smooth(5*u-i*.18))*(-1)**i
  lettering(ch,W*.5+(i*6-3*len(text))*s,yy,s,paper if scene!='type' else accent,.16)
