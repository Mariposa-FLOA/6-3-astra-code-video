"""Check the final file, not just the encoder settings. Python 3 + FFmpeg."""
import argparse, json, subprocess as sp
from fractions import Fraction as F
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('file',type=Path)
p.add_argument('size',help='WIDTHxHEIGHT')
p.add_argument('fps',type=F)
p.add_argument('frames',type=int)
p.add_argument('--silent',action='store_true')
p.add_argument('--same-audio',type=Path)
p.add_argument('--sheet',type=Path)
a=p.parse_args()
def check(ok,msg):
 if not ok:raise SystemExit('FAIL '+msg)
def probe(*opts):
 return json.loads(sp.check_output(['ffprobe','-v','error',*opts,'-of','json',str(a.file.resolve())]))
def audio(f):
 return sp.check_output(['ffmpeg','-v','error','-xerror','-i',str(f.resolve()),'-map','0:a:0','-c','copy','-f','hash','-']).strip()
streams=probe('-show_streams')['streams']
v=next(s for s in streams if s['codec_type']=='video')
au=[s for s in streams if s['codec_type']=='audio']
check(str(v['width'])+'x'+str(v['height'])==a.size,'dimensions')
check(F(v['avg_frame_rate'])==a.fps,'frame rate')
tick=F(v['time_base'])
pts=sorted(int(s['pts']) for s in probe('-select_streams','v:0','-show_entries','packet=pts')['packets'])
check(len(pts)==a.frames,'frame count')
check(all(abs(tick*(x-pts[0])-i/a.fps)<=tick for i,x in enumerate(pts)),'nonuniform timestamps')
dur=a.frames/a.fps
check(abs(F(v['duration'])-dur)<=tick,'duration')
check(bool(au)!=a.silent,'audio presence')
if au:
 s=au[0]
 check(abs(F(s['duration'])-dur)<=max(1/a.fps,F(1,40)),'audio length')
 check(abs(F(s.get('start_time','0'))-pts[0]*tick)<=1/a.fps,'audio offset')
 if a.same_audio:check(audio(a.file)==audio(a.same_audio),'audio packet hash')
elif a.same_audio:p.error('--same-audio requires sound')
cmd=['ffmpeg','-nostdin','-v','error','-xerror','-i',str(a.file.resolve())]
sp.run(cmd+['-map','0:v:0','-map','0:a?','-f','null','-'],check=True)
if a.sheet:
 n=min(24,a.frames)
 ids=[round(i*(a.frames-1)/max(1,n-1)) for i in range(n)]
 vf="select='"+'+'.join('eq(n,%d)'%i for i in ids)+"',scale=320:-2,tile=4x%d"%((n+3)//4)
 sp.run(cmd+['-n','-vf',vf,'-frames:v','1','-q:v','2',str(a.sheet.resolve())],check=True)
print('PASS',a.size,a.fps,'fps',a.frames,'frames',float(dur),'seconds',v['codec_name'],v.get('color_space'),len(au),'audio streams')
