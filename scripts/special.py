"""Optional standalone specialist shots, with music, a timeline and QC."""
import os, sys
if os.name=='nt':
    os.environ['PYTHONUTF8']='1'
    for stream in (sys.stdout,sys.stderr):
        stream.reconfigure(encoding='utf-8',errors='replace')
from studio import HERE,score
from pathlib import Path
import subprocess as sp, sys, shutil, argparse, json
p=argparse.ArgumentParser()
p.add_argument('engine',choices=['metal','blender'])
p.add_argument('output',type=Path)
p.add_argument('--size',default='960x540')
p.add_argument('--fps',type=int,default=24)
p.add_argument('--seconds',type=float,default=2)
a=p.parse_args()
w,h=map(int,a.size.split('x'));n=round(a.seconds*a.fps)
if min(w,h,a.fps,n)<1 or w%2 or h%2:p.error('invalid geometry or length')
metal=a.engine=='metal'
if metal and sys.platform!='darwin':p.error('Metal 只适用于 Mac。Windows 可改用 blender，或运行 start.py --menu。')
if not metal and os.name=='nt' and not shutil.which('blender'):
 for exe in sorted((Path(os.environ.get('ProgramFiles','C:/Program Files'))/'Blender Foundation').glob('Blender */blender.exe'),reverse=True):
  os.environ['PATH']=str(exe.parent)+os.pathsep+os.environ.get('PATH','')
  break
for name in ['ffmpeg','ffprobe']+(['bash','clang'] if metal else ['blender']):
 if not shutil.which(name):p.error('missing '+name)

root=a.output.resolve()
if root.exists():p.error('目录已存在，请换一个新目录。')
root.mkdir(parents=True,exist_ok=False)
(root/'scripts').mkdir()
for name in ['studio.py','special.py','check.py','sculpture.py','render.sh','runner.m']:
 shutil.copyfile(HERE/name,root/'scripts'/name)
(root/'assets').mkdir()
src=root/'assets'/'camellia.metal'
shutil.copyfile(HERE.parent/'assets'/src.name,src)
cue=[dict(start=0,end=n,note=164.81,scene=a.engine)]
(root/'timeline.json').write_text(json.dumps(dict(shots=cue,size=[w,h],fps=a.fps),indent=2))
sound=root/'score.wav';score(sound,cue,a.fps)
if metal:
 vid=root/'plate.mp4'
 sp.run(['bash',str(root/'scripts'/'render.sh'),str(src),str(vid),str(w),str(h),str(a.fps),'0',str(n),'2'],check=True)
 read=['-i',str(vid)];codec=['-c:v','copy']
else:
 sp.run(['blender','-b','--factory-startup','--python-exit-code','7','-P',str(root/'scripts'/'sculpture.py'),'--',str(root),str(w),str(h),str(a.fps),str(n)],check=True)
 read=['-framerate',str(a.fps),'-start_number','1','-i',str(root/'frames'/'%04d.png')]
 codec=['-c:v','libx264','-crf','16','-vf','scale=out_color_matrix=bt709,format=yuv420p','-colorspace','bt709','-color_trc','bt709','-color_primaries','bt709']
out=root/'film.mp4'
sp.run(['ffmpeg','-v','error',*read,'-i',str(sound),*codec,'-c:a','aac','-b:a','256k','-movflags','+faststart',str(out)],check=True)
sp.run([sys.executable,str(HERE/'check.py'),str(out),a.size,str(a.fps),str(n),'--sheet',str(root/'sheet.jpg')],check=True)
