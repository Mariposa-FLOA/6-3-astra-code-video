"""Replace in the project copy to add new shots. Example: night rain."""
from math import sin,exp
def draw(scene,u,W,H,d,palette,rng):
 if scene!='rain':return False
 paper,ink,light=palette
 d.rectangle((0,0,W,H),ink)
 for j in range(42):
  x=rng.random()*1.25-.12-.07*u
  height=.10+.50*rng.random()+.17*sin(4*x)
  y=H*(.81-height)
  d.rectangle((x*W,y,x*W+.07*H,H*.81),'#0D2028')
  for i in range(27):
   z=y+height*H*rng.random()
   xx=x*W+rng.random()*.066*H
   c=rng.choice([paper,light,'#854739','#6FB1A8'])
   d.rectangle((xx,z,xx+.003*H,z+.002*H),c)
   if i%2==0:
    y2=H*(.81+.19*rng.random())
    d.line((xx+sin(y2+u*10)*5,y2,xx+sin(y2+u*10)*5+.014*H,y2),c,1)
 for i in range(440):
  y=(rng.random()+u*1.8)%1
  x=(rng.random()-.09*y)%1
  d.line((x*W,y*H,x*W-.002*H,y*H+.018*H),'#355761',1)
 return True
