"""Snap cuts to nearby transient peaks without shifting the audio."""
from array import array
import subprocess,sys
def snap(path,shots,fps,total):
 raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(path.resolve()),'-t',str(total/fps),'-ac','1','-ar','8000','-f','s16le','-'])
 pcm=array('h',raw)
 if sys.byteorder!='little':pcm.byteswap()
 energy=[sum(abs(x) for x in pcm[i:i+160])/160 for i in range(0,len(pcm),160)]
 peaks=[(0,0)]
 for i in range(3,len(energy)):
  peaks.append((max(0,energy[i]-sum(energy[i-3:i])/3),round(i*.02*fps)))
 for prev,s in zip(shots,shots[1:]):
  b=s['start']
  near=[(v*(1-.5*abs(k-b)/(.18*fps)),k) for v,k in peaks if abs(k-b)<=.18*fps and prev['start']+1<k<s['end']-1]
  v,k=max(near,default=(0,b))
  if v>80:prev['end']=s['start']=k
