"""Standalone editable motion study. Python 3.9+, Pillow, FFmpeg and ffprobe."""
import os, sys
if os.name=='nt':
    os.environ['PYTHONUTF8']='1'
    for stream in (sys.stdout,sys.stderr):
        stream.reconfigure(encoding='utf-8',errors='replace')
import tempfile, argparse, json, random, shutil, sys, subprocess, wave
from math import sin, cos, exp, tau, pi
from pathlib import Path
from array import array
try:
 from PIL import Image,ImageDraw
except ImportError:
 sys.exit('Install Pillow in the same Python environment first.')
HERE=Path(__file__).resolve().parent

def ease(t):
 t=min(1,max(0,t))
 return t*t*(3-2*t)

def picture(scene,u,w,h,palette,seed):
 paper,ink,red=palette
 R=random.Random(seed)
 scale=2 if w<=1280 else 1
 W,H=w*scale,h*scale
 im=Image.new('RGB',(W,H),paper)
 d=ImageDraw.Draw(im)
 def point(x,y):return (round(W*.5+x*H),round(H*(.5+y)))
 def disc(x,y,r,c):d.ellipse([point(x-r,y-r),point(x+r,y+r)],fill=c)
 def line(pts,c,width):d.line(pts,c,max(1,round(width*H)))
 def polar(a,r):return point(cos(a)*r,sin(a)*r)
 if scene=='tide':
  disc(.1-.1*u,.13-.32*ease(1.6*u),.168,red)
  for j in range(56):
   q=j/55
   pts=[]
   for x in range(-4,W+10,max(2,W//480)):
    z=(x-W*.5)/H
    y=.015+.56*q+.088*sin(z*6+q*3-u*4)+.024*sin(13*z+4*u+q*8)+.045*cos(z*3+q-u*3)
    pts.append((x,round(H*(y+.5))))
   d.polygon(pts+[(W,H),(0,H)],paper)
   line(pts,red if j==16 else ink,.008 if j==16 else .001+.003*R.random())
  b=ease((u-.70)/.30)
  if b:disc(0,-.19*(1-b),.168+b*max(1,W/H),red)
 elif scene=='fan':
  d.rectangle((0,0,W,H),red)
  k=ease(u*1.8)
  r=.01+.46*k+ease((u-.65)/.35)*.7*W/H
  a0=-pi/2+1.28*ease(u)
  for j in range(84):
   a=a0+tau*k*j/84
   b=a0+tau*k*(j+1)/84
   m=r*(.95+.05*sin(a*7-u*7))
   d.polygon([point(0,0),polar(a,m),polar(b,m)],ink if j%2 else paper)
   line([polar(a,.17*m),polar(a,.95*m)],ink,.002)
  disc(0,0,.062*k,red)
  disc(0,0,.012*k,ink)
  z=ease((u-.76)/.24)
  if z:disc(0,0,z*max(1,W/H),ink)
 elif scene=='orbit':
  d.rectangle((0,0,W,H),ink)
  a=ease(u*3.8)
  k=1-ease((u-.54)/.39)
  for j in range(54):
   q=j/53
   theta=.98*u+.58*sin(4*u)+q*2.56
   r=(.26+.217*q)*k*min(1,W/H)
   pts=[]
   for i in range(220):
    p=6.283*i/219*a+q*3+u*4
    x,y=cos(p)*r,sin(p)*r*(.18+.38*q)
    pts.append(point(x*cos(theta)-y*sin(theta),x*sin(theta)+y*cos(theta)))
   line(pts,paper if j%7 else red,.0014)
  disc(0,0,(.056+.084*(1-k))*a,red)
 elif scene in ('lunar','rush','silkprint','coronation'):
  import lunar
  lunar.draw(scene,u,W,H,d,palette,R)
 else:
  import custom, scenes
  if not custom.draw(scene,u,W,H,d,palette,R):scenes.draw(scene,u,W,H,d,palette,R)
 return im.resize((w,h),Image.Resampling.LANCZOS) if scale==2 else im

def score(path,shots,fps):
 sr=48000
 with wave.open(str(path),'wb') as f:
  f.setparams((2,2,sr,0,'NONE',''))
  for j,s in enumerate(shots):
   length=round(s['end']*sr/fps)-round(s['start']*sr/fps)
   seg=array('h')
   for n in range(length):
    t=n/sr;u=n/length
    k=int(u*4); x=(u*4-k)*length/(4*sr)
    freq=s['note']*[1,1.5,2,1.125][k]
    bell=(sin(tau*freq*x)+.26*sin(tau*freq*3.006*x))*exp(-6*x)*(1-exp(-280*x))
    bass=sin(tau*(49*t+1.45*(1-exp(-36*t))))*exp(-5*t)
    wind=sin(tau*73.415*t)*sin(pi*u)**3
    gate=min(1,n/150,(length-n)/min(.19*sr,length/6))
    v=(.39*bass+.135*wind)*gate
    for side in (-1,1):
     seg.append(int(30000*(v+gate*.29*bell*(1+.24*side*(-1)**k))))
   if sys.byteorder!='little':seg.byteswap()
   f.writeframes(seg.tobytes())

def main():
 ap=argparse.ArgumentParser()
 ap.add_argument('project',type=Path,nargs='?')
 ap.add_argument('--list',action='store_true')
 group=ap.add_mutually_exclusive_group()
 group.add_argument('--preset',choices=['ink','peaks','retro','club','vj'])
 ap.add_argument('--vj',type=float,metavar='0..1')
 ap.add_argument('--beats',type=Path)
 ap.add_argument('--snap',action='store_true')
 ap.add_argument('--seconds',type=float)
 ap.add_argument('--size')
 ap.add_argument('--fps',type=int)
 group.add_argument('--spec',type=Path,default=HERE.parent/'assets'/'film.json')
 ap.add_argument('--music',type=Path)
 opt=ap.parse_args()
 if opt.list:
  print('ink  朱砂折扇 | peaks  雾岭飞鸟 | retro  模拟信号 | club  黑胶动字 | vj  月冕')
  return
 if not opt.project:ap.error('choose an output directory')
 if opt.snap and not opt.music:ap.error('--snap needs --music')
 if opt.project.exists():ap.error('目录已存在，未覆盖任何文件。请另选目录或用 start.py 自动编号。')
 if opt.music and not opt.music.is_file():ap.error('找不到音乐文件，请检查路径。')
 if opt.preset:
  opt.spec=HERE.parent/'assets'/(opt.preset+'.json')
  if opt.preset=='ink' and not opt.spec.exists():opt.spec=HERE.parent/'assets'/'film.json'
 if not opt.spec.is_file():ap.error('找不到分镜文件 '+str(opt.spec))
 for tool in ('ffmpeg','ffprobe'):
  if not shutil.which(tool):sys.exit('Missing '+tool+' on PATH')
 cfg=json.loads(opt.spec.read_text(encoding='utf8'))
 level=(1 if opt.beats else cfg.get('vj',0)) if opt.vj is None else opt.vj
 if not 0<=level<=1:ap.error('--vj 强度请填 0 到 1')
 if opt.beats and not opt.beats.is_file():ap.error('找不到节奏表')
 if opt.beats and not level:ap.error('--beats 需要非零强度')
 cfg['vj']=level
 if opt.size:
  dims=opt.size.lower().replace('×','x').split('x')
  if len(dims)!=2 or not all(i.isdecimal() for i in dims):ap.error('尺寸示例 1080x1920，宽高均为偶数。')
  cfg['size']=list(map(int,dims))
 if not cfg['shots'] or any(s['seconds']<=0 for s in cfg['shots']):ap.error('请提供时长大于零的镜头。')
 if opt.fps is not None:cfg['fps']=opt.fps
 if opt.seconds is not None:
  scale=opt.seconds/sum(s['seconds'] for s in cfg['shots'])
  for s in cfg['shots']:s['seconds']*=scale
 w,h=cfg['size'];fps=cfg['fps'];shots=cfg['shots']
 if not all(type(v)==int and v>0 for v in (w,h,fps)) or w%2 or h%2 or not shots:sys.exit('Invalid dimensions, fps or shots')
 seconds=0;total=0
 for s in shots:
  s['start']=total;seconds+=s['seconds'];total=round(seconds*fps);s['end']=total
  if total<=s['start'] or s['note']<=0:sys.exit('Invalid shot')
 if opt.snap:
  from rhythm import snap
  snap(opt.music,shots,fps,total)
  for s in shots:s['seconds']=(s['end']-s['start'])/fps
 root=opt.project.resolve()
 with tempfile.TemporaryDirectory() as temp:
  if opt.music:
   prepared=Path(temp)/'score.wav'
   subprocess.run(['ffmpeg','-nostdin','-v','error','-i',str(opt.music.resolve()),'-map','0:a:0','-t',str(total/fps),'-ac','2','-ar','48000','-c:a','pcm_s16le',str(prepared)],check=True)
   with wave.open(str(prepared)) as wav:
    if wav.getnframes()<round(total*48000/fps)-1:
     ap.error(f'音乐只有 {wav.getnframes()/48000:.3f} 秒，成片需要 {total/fps:.3f} 秒。请换曲或用 --seconds 缩短时长。')
  if level:
   import pulse
   if not opt.music:
    prepared=Path(temp)/'score.wav'
    score(prepared,shots,fps)
   cues=pulse.prepare(Path(temp),fps,total,level,opt.beats)
  root.mkdir(parents=True,exist_ok=False)
  for sub in ['assets','scripts']:(root/sub).mkdir()
  for name in ['studio.py','check.py','scenes.py','rhythm.py','custom.py','pulse.py','lunar.py']:shutil.copyfile(HERE/name,root/'scripts'/name)
  for file in ('start.py','requirements.txt','Start-Windows.cmd'):
   src=HERE.parent/file
   if src.is_file():shutil.copyfile(src,root/file)
  for src in (HERE.parent/'assets').glob('*.json'):
   if src.name in ('ink.json','peaks.json','club.json','retro.json','rain.json','vj.json'):shutil.copyfile(src,root/'assets'/src.name)
  (root/'assets'/'film.json').write_text(json.dumps(cfg,ensure_ascii=False,indent=2),encoding='utf8')
  (root/'timeline.json').write_text(json.dumps(cfg,ensure_ascii=False,indent=2),encoding='utf8')
  sound=root/'score.wav'
  if level:shutil.copyfile(Path(temp)/"beat-map.csv",root/"beat-map.csv")
  if opt.music or level:shutil.copyfile(prepared,sound)
  else:score(sound,shots,fps)
 out=root/'film.mp4';size=f'{w}x{h}'
 cmd=['ffmpeg','-nostdin','-v','error','-f','rawvideo','-pixel_format','rgb24','-video_size',size,'-framerate',str(fps),'-i','pipe:0','-i',str(sound),'-vf','scale=out_color_matrix=bt709,format=yuv420p','-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709','-c:v','libx264','-preset','fast','-crf','16','-c:a','aac','-b:a','256k','-movflags','+faststart',str(out)]
 with subprocess.Popen(cmd,stdin=subprocess.PIPE) as enc:
  for j,s in enumerate(shots):
   print(s['scene'],s['start'],s['end'],flush=True)
   for i in range(s['start'],s['end']):
    u=(i-s['start'])/max(1,s['end']-s['start']-1)
    frame=picture(s['scene'],u,w,h,cfg['palette'],cfg['seed']+j)
    if level:frame=pulse.apply(frame,cues[i],i/fps)
    enc.stdin.write(frame.tobytes())
 if enc.returncode:sys.exit(enc.returncode)
 subprocess.run([sys.executable,str(root/'scripts'/'check.py'),str(out),size,str(fps),str(total),'--sheet',str(root/'sheet.jpg')],check=True)
 print('成片',out)
 print('改剪分镜',root/'assets'/'film.json')
if __name__=='__main__':
 try:main()
 except (OSError,KeyError,TypeError,ValueError,ZeroDivisionError,subprocess.CalledProcessError) as e:
  sys.exit('制作未完成，请检查分镜、文件与编码环境。'+str(e))
