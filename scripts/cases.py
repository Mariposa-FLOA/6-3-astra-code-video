"""Search anonymized production metadata. Suggestions are editorial."""
import os, sys
if os.name=='nt':
    os.environ['PYTHONUTF8']='1'
    for stream in (sys.stdout,sys.stderr):
        stream.reconfigure(encoding='utf-8',errors='replace')
import argparse,json
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('terms',nargs='*')
p.add_argument('--limit',type=int,default=5)
p.add_argument('--portrait',action='store_true')
p.add_argument('--seconds',type=float)
a=p.parse_args()
cards=[]
for line in (Path(__file__).resolve().parents[1]/'assets'/'cases.jsonl').read_text(encoding='utf8').splitlines():
 c=json.loads(line);w,h=c.get('size',[0,0])
 if a.portrait and w<=0 or a.portrait and h<=w:continue
 if not all(t.casefold() in line.casefold() for t in a.terms):continue
 tags=set(c['topics'])
 if tags & {'水墨山水','历史复原','城市夜景'}:tip='用远中近三层遮挡试镜，近景速度高于远景。需要真实空间时建模复核视差。'
 elif tags & {'建筑空间','光影材质','液态玻璃'} or c['category']=='三维':tip='先用灰模验证镜头，再测试粗糙度、接触阴影与反射。'
 elif tags & {'动态排版','时尚设计','声画同步'}:tip='用音乐重拍控制切点，在弱拍完成字形遮罩与回弹。'
 elif tags & {'复古像素','声学处理'}:tip='以波形幅度驱动扫描线，保留一次突然静音的停顿。'
 elif tags & {'程序动画','粒子流体','科学可视化'}:tip='用同一个连续参数驱动几何与声音，先验首尾轮廓。'
 else:tip='围绕一个动作分解建立、变化、结果，跨镜保留运动方向。'
 cards.append((abs(c.get('seconds',1e8)-a.seconds) if a.seconds else 0,c,tip))
print('匹配',len(cards))
for _,c,tip in sorted(cards,key=lambda x:x[0])[:max(0,a.limit)]:
 print(json.dumps(dict(c,制作建议=tip),ensure_ascii=False))
