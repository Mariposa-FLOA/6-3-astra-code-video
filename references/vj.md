# 月冕 · 镜头与声音

## 选择路径

先读用户给的音乐、参考视频和禁用项。希望像 VJ，先明确主角、表面纹理、重拍出现的物件。只提出风格时从描述推导，不要求用户选择命令。用户想看方案就停在设计阶段，要求制作就跑通镜头与验片。

- 通用版为 8 秒、24 fps 的平面动态图形。Windows 双击 Start-Windows.cmd 选第 5 项。也可运行下方命令，输出到新目录。
- Mac 高细节版为横屏 30 秒。实际使用的双阶段着色器会绘制鳞片、天球仪、冠冕、海面、霓虹城和灯廊。需要可用的 Apple GPU、clang、Pillow、FFmpeg 与 ffprobe。月面由噪声计算。示例没有片尾标题、商业歌曲或真实月面贴图。

```sh
python3 start.py --setup --preset vj
python3 start.py --preset vj --size 540x720 --seconds 12 --music track.wav --snap
python3 start.py --preset peaks --vj 0.4 --music track.wav
# Mac，先使用 start.py --setup --doctor 准备 .venv
.venv/bin/python scripts/moon.py outputs/moon
.venv/bin/python scripts/moon.py outputs/uhd --size 3840x2160 --fps 60 --music track.wav
```

Windows 下把 python3 换成 py -3。输入音乐用自己有权使用的本地文件，预先剪出需要的段落，长度至少覆盖所选片长。无外部音乐时自动合成。通用版使用 --seconds 调整长度。Metal 版使用固定的 30 秒镜头表，支持 24、30、60 fps。新音乐控制视觉效果，镜头编排仍按原先 49 拍设计，换节奏时根据新曲的段落重调 stage、eclipse 和粒子触发窗口。

## 卡点怎么改

--snap 在附近找切点，可能改变各镜长度。--vj 0 到 1 控制音乐响应强度，不改音乐速度。轻量版设为 0 关闭该层，Metal 版设为 0 仍保留预设镜头运动。锁定时间线就不用 --snap。

scripts/pulse.py 按 10 毫秒窗口测低频和高频的能量变化，筛选瞬态峰。impact 是间隔较大的低频冲击，kick 是一般低频峰，accent 是短促的亮音。它们是制作提示，可能误识别人声或漏掉弱拍。听完再检查触发点。低频控制镜头冲击和回弹，短音控制分片、套色偏移。别把每个鼓点都变成整屏白闪。高对比频闪敏感者请先降低强度、避免快速反相，并检查实际播放。

输出的 beat-map.csv 为 UTF-8 文本，第一帧编号 0。按原帧率改好再传 --beats，改帧率后按秒换算或重新分析。不同曲目不要直接复用旧表。

```csv
frame,kind,power
12,kick,0.55
31,accent,0.4
48,impact,0.9
```

在通用版生成的工程目录中运行以下命令，保留原音轨与已确认镜头。菜单直接重渲会重新分析音乐，手动编辑表要显式传入 --beats。

```sh
python3 start.py --setup --music score.wav --beats beat-map.csv --out ../take-02
```

Metal 工程改 assets/moon.metal，在装有 Pillow 的环境中运行 python3 scripts/moon.py ../take-02 --music score.wav --beats beat-map.csv，同时传回原来的 --fps 和 --size。timeline.json 是摘要，改镜头本身请改着色器。检查全片音画对齐，换图不换曲时比对音轨。

## 新题材的导演方法

1. 第一镜选一个足够辨认的物件，最后再见到它时必须已经发生变化。先决定最想记住的一帧，倒推动作和机位。保留同一主角或纹理跨越多个画风。没有要求时只在落版用一次字标，说明、参数、关注提示放在发布文案。
2. 写相邻镜头的接缝。近景翅脉的金线接冠尖，蓝宝石的切面接棱镜灯墙，花瓣的张开接蝶翼。可以借轮廓、方向、色彩、遮挡或声响。新片要换自己的物件与因果，不能只换色。
3. 给不同段落分配不同的镜头距离和运动速度。先近到看不清全貌，再抽离显形。强拍可让前景从镜头边上擦过，切分拍短暂错版，落点稳定主角。审片时逐个删掉没有新增信息的正面重复镜头。
4. 对“像 PPT”优先检查静态等时章节、说明字是否遮住主体、切换是否仅靠溶解。对“冲击不足”先看低频落点和前后速度差，再考虑镜像、分屏和色差。检查横竖版的主体边缘、极细线闪烁、片尾阅读时间及手机缩略图。
