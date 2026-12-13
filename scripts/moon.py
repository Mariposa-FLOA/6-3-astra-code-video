"""Thirty-second Metal edition. No network or external textures required."""
import argparse
import json
import os
import shutil
import subprocess as sp
import sys
import tempfile
import wave
from array import array
from pathlib import Path

from studio import HERE, score
from pulse import prepare

p = argparse.ArgumentParser(description=__doc__)
p.add_argument('project', type=Path)
p.add_argument('--music', type=Path)
p.add_argument('--beats',type=Path)
p.add_argument('--vj',type=float,default=.9)
p.add_argument('--size',choices=['960x540','1920x1080','3840x2160'],default='960x540')
p.add_argument('--fps',choices=[24,30,60],type=int,default=30)
a=p.parse_args()
if sys.platform!='darwin':
    p.error('需要 Mac。其他平台请用 start.py --preset vj')
if not 0<=a.vj<=1:
    p.error('--vj 取值 0 到 1')
for tool in ('clang','ffmpeg','ffprobe'):
    if not shutil.which(tool):p.error('缺少 '+tool)
root=a.project.resolve()
if root.exists():p.error('请选择新目录')
w,h=a.size.split('x')
fps=a.fps
count=30*fps
keys=[0,5,9,13,17,21,25,29,33,37,41,45,49]
names=['wing','crown','orrery','city','hall','pop','flock','sea','crystal','petals','swarm','return']
shots=[dict(scene=name,start=round(x*count/49),end=round(y*count/49),note=note)
       for x,y,name,note in zip(keys,keys[1:],names,[110,146.83,164.81,220,110,130.81,146.83,110,196,164.81,146.83,110])]
with tempfile.TemporaryDirectory() as folder:
    sound=Path(folder)/'score.wav'
    if a.music:
        sp.run(['ffmpeg','-nostdin','-v','error','-i',str(a.music.resolve()),'-vn','-t','30','-ac','2','-ar','48000','-c:a','pcm_s16le',str(sound)],check=True)
        with wave.open(str(sound)) as wav:
            if wav.getnframes()<1440000:p.error('音乐需要至少 30 秒')
    else:
        score(sound,shots,fps)
    root.mkdir(parents=True)
    shutil.copyfile(sound,root/'score.wav')
(root/'scripts').mkdir()
(root/'assets').mkdir()
for name in ('moon.m','moon.py','check.py','pulse.py','studio.py'):
    shutil.copyfile(HERE/name,root/'scripts'/name)
shutil.copyfile(HERE.parent/'assets/moon.metal',root/'assets/moon.metal')
shutil.copyfile(HERE.parent/'requirements.txt',root/'requirements.txt')
(root/'timeline.json').write_text(json.dumps(dict(fps=fps,size=a.size,vj=a.vj,shots=shots),indent=2))
curves=prepare(root,fps,count,a.vj,a.beats)
data=array('f')
for i,(kick,accent,impact) in enumerate(curves):
    data.extend([impact,kick,accent,kick*(1 if int(i*49/count)%2 else -1)])
(root/'pulse.bin').write_bytes(data.tobytes())
with tempfile.TemporaryDirectory() as folder:
    binary=Path(folder)/'run'
    sp.run(['clang','-O3','-ffast-math','-fobjc-arc','-framework','Foundation','-framework','Metal','scripts/moon.m','-o',str(binary)],cwd=root,check=True)
    with sp.Popen([str(binary),'assets/moon.metal',w,h,str(fps),'0',str(count),'3'],cwd=root,stdout=sp.PIPE) as proc:
        try:
            sp.run(['ffmpeg','-nostdin','-v','error','-f','rawvideo','-s',a.size,'-r',str(fps),'-pix_fmt','rgba','-i','-','-i','score.wav','-vf','scale=out_color_matrix=bt709,format=yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:v','libx264','-preset','veryfast','-crf','16','-c:a','aac','-b:a','256k','-movflags','+faststart','film.mp4'],cwd=root,stdin=proc.stdout,check=True)
        finally:
            proc.stdout.close()
    if proc.returncode:sys.exit(proc.returncode)
sp.run([sys.executable,'scripts/check.py','film.mp4',a.size,str(fps),str(count),'--sheet','sheet.jpg'],cwd=root,check=True)
print(root/'film.mp4')
