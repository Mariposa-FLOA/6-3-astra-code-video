# 用自己的想法开拍

用户只需给自然语言。助手从现在的 brief 出发，结合方向笔记，把风格词转成运动、构图、质感和声音。例如“雨夜的重庆，拍一支没有人的香水广告，旧港片质感”可以先让雨线连成江岸楼群，再让橙色窗灯在弧形玻璃里折射，最后一次擦镜才看见瓶身。镜位从水面到斜侧微距，雨声渐变为喷头气声。不能只做一张雨城背景。

先在工作区复制 start.py、scripts、assets 和 requirements.txt，进入副本。所有命令都在副本里运行。目标目录必须尚不存在。确认 Python 3.9+、Pillow、含 libx264 和 AAC 的 FFmpeg 及 ffprobe 可用。Windows 可以用 py 代替 python3。需要安装时运行 python3 start.py --setup --doctor。以下命令使用虚拟环境中的 Python，macOS / Linux 可先执行 source .venv/bin/activate，Windows 可直接用 .venv\Scripts\python.exe。

## 自定义镜头

在 scripts/custom.py 写新 scene 的分支，画完返回 True。看 rain 的独立示范，未处理返回 False 让内置场景接管。draw 接收 scene、进度 u、实际绘制宽高 W 和 H、Pillow 绘图对象 d、三色 palette 与固定种子的 rng。u 从 0 到 1，动画从进度推导，每帧使用相同随机序列。画面按实际宽高归一化。复杂空间可直接另写 Blender Python 或 Metal 镜头再按公共时间线合成。

复制 assets/rain.json 改成自己的分镜。size 是偶数宽高，fps 是整数，seed 决定纹理，palette 是纸色、墨色和强调色。每镜写 scene、seconds、note（合成音高 Hz）、action（动作描述）。脚本按 scene 调用代码，修改 action 文字不会改变图形。自然语言理解和新镜头编程由 AI 助手完成。

```sh
python3 scripts/studio.py outputs/night --spec assets/rain.json
python3 scripts/studio.py outputs/mv --preset club --music track.wav --seconds 15 --snap
python3 scripts/studio.py outputs/test --preset peaks --size 540x720 --fps 30
```

--seconds 等比调整镜头时长。--music 使用已经剪好的音频从头取等长段落。--snap 在切点左右 180 毫秒内寻找明显的短时能量上升，保留总时长。无音乐时生成简单的合成节拍。studio.py 产出 film.mp4、sheet.jpg、score.wav、timeline.json 和独立代码。进入生成的工程后编辑 assets/film.json，执行 python3 scripts/studio.py ../edition-2 --music score.wav 即可保留音轨重渲。指定预设请在完整工具包中运行。

## 专项镜头

```sh
python3 scripts/special.py metal outputs/bloom
python3 scripts/special.py blender outputs/rings --size 960x540 --fps 24 --seconds 2
```

两者输出带声单镜头和可再渲代码。Metal 需要 macOS、Metal GPU 和 clang，山茶动画按两秒设计，延长需改着色器时间映射。Blender 需要 PATH 内有 blender，本地用 5.2 验证。银环版另存 shot.blend 与 PNG 帧，使用 Cycles，较慢。默认先小样。多镜头混剪与定制音轨由助手另行合成。不要把同名已存在的工程当输出目录。

## 灵感筛选

```sh
python3 scripts/cases.py Blender --seconds 30 --limit 3
python3 scripts/cases.py 声画同步 --portrait
python3 scripts/cases.py 64KiB
```

多个词同时命中，时长按接近程度排序。C 开头的编号只对应本地参数卡。字段来自公开 CC0 名录的结构化信息与自动标签，少数有重写的主题摘要。缺失工具不代表没有用工具。标签与推荐不代表创作者原话。
