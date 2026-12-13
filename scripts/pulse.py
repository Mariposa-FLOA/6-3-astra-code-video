"""Offline onset detector and frame-accurate envelopes. Input: stereo 48 kHz PCM."""
import csv
import math
import sys
import wave
from array import array
from pathlib import Path
from statistics import median

from PIL import Image, ImageChops


def analyze(sound, fps, count):
    levels = []
    low = 0.0
    with wave.open(str(sound), 'rb') as audio:
        rate = audio.getframerate()
        assert audio.getnchannels() == audio.getsampwidth() == 2
        alpha = 1 - math.exp(-2 * math.pi * 145 / rate)
        while True:
            data = array('h', audio.readframes(rate // 100))
            if not data:
                break
            if sys.byteorder != 'little':
                data.byteswap()
            bass = treble = 0.0
            for left, right in zip(data[::2], data[1::2]):
                sample = (left + right) / 65536
                low += alpha * (sample - low)
                bass += low * low
                treble += (sample - low) ** 2
            levels.append((math.sqrt(bass * 2 / len(data)), math.sqrt(treble * 2 / len(data))))
    peaks = []
    for i, level in enumerate(levels):
        prev = levels[max(0, i - 5):i]
        peaks.append([max(0, value - sum(p[k] for p in prev) / max(1,len(prev)))
                      for k,value in enumerate(level)])
    scales = [max(.006, sorted(row[k] for row in peaks)[int(.97*len(peaks))]) for k in (0,1)]
    strength = [max(lo / scales[0], hi / scales[1]) for lo,hi in peaks]
    events = []
    candidates = []
    for i,v in enumerate(strength):
        floor = median(strength[max(0,i-21):i+22])
        if v < max(.31, floor * 2.5) or v < max(strength[max(0,i-5):i+6]):
            continue
        if candidates and i - candidates[-1] < 12:
            if v > strength[candidates[-1]]:
                candidates[-1] = i
        else:
            candidates.append(i)
    last = -200
    for i in candidates:
        low,high = [peaks[i][k]/scales[k] for k in (0,1)]
        kind = 'accent'
        if low >= .55 * high and low > .3:
            kind = 'kick'
            if low > .72 and i-last >= 115:
                kind,last = 'impact',i
        frame=min(count-1,round(i*fps/100))
        events.append((frame,kind,round(min(1,strength[i]*.88),4)))
    return events


def prepare(root, fps, count, level, override=None):
    if override:
        with Path(override).open(encoding='utf-8-sig', newline='') as f:
            reader = csv.DictReader(f)
            if not {'frame','kind','power'}.issubset(reader.fieldnames or []):
                raise ValueError('节奏表缺少 frame、kind、power 列')
            events = [(int(r['frame']),r['kind'],float(r['power'])) for r in reader]
    else:
        events = analyze(root/'score.wav',fps,count)
    envelope = [[0.,0.,0.] for _ in range(count)]
    for frame,kind,power in events:
        if kind not in ('impact','kick','accent') or not 0<=frame<count or not 0<=power<=1:
            raise ValueError('节奏表需使用范围内的帧号、impact/kick/accent 和 0–1 强度')
        decays = {'impact':(.15,.0,.12),'kick':(.095,.0,.0),'accent':(.0,.070,.0)}
        for j,tau in enumerate(decays[kind]):
            if not tau:
                continue
            for k in range(frame,min(count,frame+round(.68*fps))):
                envelope[k][j]=max(envelope[k][j],level*power*math.exp(-(k-frame)/(tau*fps)))
    with (root/'beat-map.csv').open('w',encoding='utf8',newline='') as out:
        writer=csv.writer(out)
        writer.writerow(('frame','kind','power'))
        writer.writerows(events)
    print('VJ',len(events),'个触发点',flush=True)
    return envelope


def apply(frame, cue, t):
    bass,accent,impact = cue
    if max(cue)<.015:
        return frame
    w,h = frame.size
    if bass>.015:
        a=.102*bass+.058*impact
        dx=w*a*(.52+.17*math.sin(t*3.8))
        frame=frame.resize((w,h),Image.Resampling.BICUBIC,box=(dx,a*h*.5,w*(1-a)+dx,h*(1-a*.5)))
    if accent>.05:
        red,green,blue=frame.split()
        offset=round(min(w,h)*.013*accent)
        frame=Image.merge('RGB',(ImageChops.offset(red,offset,0),green,ImageChops.offset(blue,-offset,0)))
        y=int((.25+.17*math.sin(t*19))*h)
        band=frame.crop((0,y,w,y+max(1,h//9)))
        frame.paste(ImageChops.offset(band,round(w*.062*accent),0),(0,y))
    if impact>.09:
        echo=frame.resize((w,h),Image.Resampling.BILINEAR,box=(.125*w,.125*h,.875*w,.875*h))
        frame=Image.blend(frame,ImageChops.screen(frame,echo),impact*.32)
    return frame
