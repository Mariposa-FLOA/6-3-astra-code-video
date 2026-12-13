# 6.3Astra代码视频

**给编程助手一句画面描述，让它设计镜头、写动画、合成声音，交付一支可以继续修改的短片。** 可以从零创作，也可以先跑下面任意一种效果。

![六种代码镜头的实际渲染帧](media/overview.jpg)

从左到右，第一行是朱砂折扇、雾岭飞鸟、复古示波，第二行是黑胶动字、山茶绽放、银环雕塑。

## 装进 Codex

在终端运行，已有同名目录请先检查版本。

```sh
git clone https://github.com/Mariposa-FLOA/6-3-astra-code-video.git "$HOME/.codex/skills/6-3-astra-code-video"
```

也可以下载仓库 ZIP，解压后将包含 SKILL.md 的目录改名为 6-3-astra-code-video，放到 Codex 的 skills 目录。新开会话，直接说你想做什么。

> 用 $6-3-astra-code-video 做一条 15 秒香水广告。雨夜重庆，旧港片色调，不出人物。最后才发现整座城都倒映在瓶子上。先给我看两秒转场。

> 用 $6-3-astra-code-video 给这段音乐做一条 30 秒竖屏时装短片。不要跳舞，用字、光影和城市空间卡点。技术你选。

> 用 $6-3-astra-code-video 先给我三个差异明显的方向，我选完再拍。

用户描述决定风格。助手会在项目副本里编写新场景。命令行本身只执行已经写好的镜头。名称不绑定模型，无需专用 API 密钥。

## 先试一支带声样片

进入仓库根目录。准备 Python 3.9+、可在终端调用的 FFmpeg 和 ffprobe。FFmpeg 需支持 libx264 和 AAC。建议使用独立 Python 环境。

```sh
python3 -m pip install -r requirements.txt
python3 scripts/studio.py outputs/first --preset ink
```

打开 outputs/first/film.mp4。目录中还有分镜、时间线、音轨、接触表和可改的代码。每次使用新的输出目录。依赖就绪后可离线运行。

| 想试什么 | 命令 |
| --- | --- |
| 层叠山色与飞鸟 | python3 scripts/studio.py outputs/hills --preset peaks |
| 复古终端 | python3 scripts/studio.py outputs/crt --preset retro |
| 黑胶与动字 | python3 scripts/studio.py outputs/dance --preset club |
| 自写镜头示范 | python3 scripts/studio.py outputs/rain --spec assets/rain.json |
| Metal 山茶，需 Mac 和 clang | python3 scripts/special.py metal outputs/flower |
| 三维银环，需 Blender | python3 scripts/special.py blender outputs/rings |

通用路线可加 --size 1080x1920、--fps 30、--seconds 15 或 --music track.wav --snap。先从低分辨率试镜，确认构图和节奏再做高分辨率。复杂三维、双语字幕及商业级混音按项目定制。

## 案例库与制作方法

内置 **1,063 条匿名案例参数卡**，从公开 CC0 名录提取类别、可用工具、时长和画幅，另做主题标签。没有打包第三方视频、账号或外链。可运行示例与参数卡分开，搜索结果中的建议由本项目生成。试试：

```sh
python3 scripts/cases.py Blender --seconds 30 --limit 3
python3 scripts/cases.py 声画同步 --portrait
```

[自定义镜头与卡点](references/start.md) · [五种导演方法](references/direction.md) · [渲染与验片](references/production.md)
