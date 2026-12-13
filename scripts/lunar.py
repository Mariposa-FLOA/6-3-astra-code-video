"""A portable, text-free poster study. Geometry is redrawn for each frame."""
import math
from math import cos, sin, pi, tau
from PIL import ImageColor


def blend(a,b,t):
    return tuple(int(i+(j-i)*t) for i,j in zip(a,b))


def draw(scene, u, W, H, d, palette, rng):
    paper,dark,gold = [ImageColor.getrgb(c) for c in palette]
    m=min(W,H)
    blue=(25,72,255)
    sky=(13,29,89)
    def pt(x,y):
        return round(W*.5+m*x),round(H*.5+m*y)
    def stroke(path,col,size):
        d.line(path,col,max(1,round(m*size)))
    def disk(x,y,r,c):
        d.ellipse([pt(x-r,y-r),pt(x+r,y+r)],fill=c)
    def moth(x,y,s,a,phase,color,trim):
        def at(v,w):
            return pt(x+s*(v*cos(a)-w*sin(a)),y+s*(v*sin(a)+w*cos(a)))
        for side in (-1,1):
            tilt=.62+.35*sin(phase+side*.22)
            for part in (0,1):
                for level in range(6):
                    path=[at(0,0)]
                    for k in range(57):
                        t=k/56
                        ang=(-1.05+1.25*t) if part else (-.20+1.64*t)
                        length=(1.13-.51*t if part else .57+.07*sin(pi*t))
                        length*=sin(pi*t)**.26*(1-.087*level)*(1+.026*sin(14*pi*t))
                        path.append(at(side*tilt*length*cos(ang),length*sin(ang)))
                    col=[(2,4,17),trim,dark,color,blend(color,paper,.21),color][level]
                    d.polygon(path,fill=col)
                for j in range(1,12):
                    stroke([at(0,0),path[round(j*56/12)]],dark,.002)
            stroke([at(0,-.12),at(side*.09,-.35),at(side*.19,-.42)],paper,.002)
        stroke([at(0,-.22),at(0,.33)],(4,5,18),s*.049)
    d.rectangle((0,0,W,H),dark)
    if scene=='silkprint':
        colors=[gold,(255,42,119),blue,paper]
        pitch=m*(.29+.71*abs(2*u-1)**3)
        nx=math.ceil(W/(2*pitch))+1
        ny=math.ceil(H/(2*pitch))+1
        for j in range(-ny,ny+1):
            for i in range(-nx,nx+1):
                cx=W*.5+pitch*(i+.21*sin(u*tau)*(1 if j%2 else -1))
                cy=H*.5+pitch*j
                l,r=round(cx-pitch/2),round(cx+pitch/2)
                top,bottom=round(cy-pitch/2),round(cy+pitch/2)
                if r<0 or l>W or bottom<0 or top>H: continue
                k=(i+2*j+int(4*u))%4
                d.rectangle((l,top,r,bottom),colors[k])
                moth((cx-W*.5)/m,(cy-H*.5)/m,.52*pitch/m,.12*sin(tau*u),u*12+i+j,colors[(k+2)%4],paper)
        return
    if scene=='rush':
        for i in range(26,0,-1):
            z=i-(u*7)%1
            r=1.9/(z+.08)
            a=.147*(i+int(u*7))-.86*u
            poly=[pt(r*cos(a+tau*k/4),r*sin(a+tau*k/4)) for k in range(5)]
            hue=gold if (i+int(u*7))%3==0 else blue
            stroke(poly,blend(dark,hue,min(1,4/z)),.021)
            stroke(poly,blend(hue,paper,.36),.0025)
        moth(.23*sin(u*tau),.08*cos(2*tau*u),.14+.32*u,.71*sin(tau*u),u*16,blue,gold)
        return
    final=scene=='coronation'
    for i in range(80,0,-1):
        disk(0,0,.319+i*.005,blend(dark,sky,(1-i/80)**2))
    for i in range(102):
        angle=tau*i/102+.28*u
        r=.38+.18*rng.random()+.045*sin(12*u+i)
        stroke([pt(j*cos(angle),j*sin(angle)) for j in (.24,r)],blend(dark,gold,.33+.53*rng.random()),.0016)
    disk(0,0,.335,paper);disk(0,0,.331,gold)
    disk(-.068+.06*u,.0,.287,dark)
    for j in range(3):
        path=[]
        for i in range(181):
            a=tau*i/180
            x,y=.49*cos(a),.25*sin(a)*sin(j+u*3.8)
            alpha=.6*j+u*1.7
            path.append(pt(x*cos(alpha)-y*sin(alpha),x*sin(alpha)+y*cos(alpha)))
        stroke(path,gold,.0014)
    if final:
        for j in range(34):
            a=j*2.4+u*3
            r=(1-u)**2*(.54+rng.random())
            if r>.15:moth(r*cos(a),r*sin(a),.041,a,j+u*20,gold,paper)
    scale=.391+(.0 if final else 1.81*(1-u)**5)
    moth(0,.06 if final else 0,scale,.33*sin(tau*u)*(1-u),u*12+1.3,blue,gold)
    if final:
        y=-.18-.41*(1-u)**5
        for j in range(-2,3):
            x=.059*j
            p=[pt(x-.046,y),pt(x,y-.146+.027*abs(j)),pt(x+.046,y),pt(x-.046,y)]
            stroke(p,gold,.009);stroke(p,paper,.002)
            disk(x,y-.039,.012,blue)
        stroke([pt(-.162,y),pt(.162,y)],gold,.019)
