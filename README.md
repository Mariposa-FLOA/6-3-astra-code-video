![6.3 Astra 代码视频 · Code Video](media/astra.svg)

<p align="center">
  <a href="#start"><strong>安装 Skill</strong></a>　 ·　 <a href="#gallery">看六支样片</a>　 ·　 <a href="#render">本地渲染</a>　 ·　 <a href="#library">案例库</a>
</p>

**说出你想拍的画面，让 Codex 写出镜头。** 你可以从一句话、一段音乐或一张分镜开始。成片之外，你还能拿到分镜表、独立音轨和可以继续修改的代码。

> 雨夜的重庆，江面上全是橙色的灯。镜头慢慢拉远，才发现整座城倒映在一只香水瓶上。拍成 15 秒的老港片，不要人物。先给我看两秒转场。

<a id="start"></a>

## 01　把这句话发给 Codex

```text
请安装这个 Skill，检查依赖，再用朱砂折扇渲染一支带声音的样片。
https://github.com/Mariposa-FLOA/6-3-astra-code-video
```

安装后新开对话，输入 `$6-3-astra-code-video`，接着说你想拍什么。**不必先选模板**，助手可以为新题材编写新场景。

<details>
<summary><strong>手动安装</strong>　·　终端或 ZIP</summary>

在 macOS 或 Linux 终端运行。若已安装同名 Skill，请先检查版本。

```sh
git clone https://github.com/Mariposa-FLOA/6-3-astra-code-video.git "$HOME/.codex/skills/6-3-astra-code-video"
```

也可以 [下载 ZIP](https://github.com/Mariposa-FLOA/6-3-astra-code-video/archive/refs/heads/main.zip)，解压后把含 `SKILL.md` 的文件夹改名为 `6-3-astra-code-video`，放进 Codex 的 skills 目录。

</details>

<a id="gallery"></a>

## 02　六个镜头，六种做法

下方动图截自实际渲染。点击镜头名称查看分镜或源码，带声版本可在本地生成。

| [01　朱砂折扇](assets/film.json) | [02　雾岭飞鸟](assets/peaks.json) |
| :--- | :--- |
| ![朱砂越过波纹，展开成扇](media/ink.gif) | ![雾中山脊随镜头分层移动](media/peaks.gif) |
| **线条与形变** · `ink` | **景深与视差** · `peaks` |
| [03　模拟信号](assets/retro.json) | [04　黑胶动字](assets/club.json) |
| ![示波器亮起，信号收束](media/retro.gif) | ![黑胶旋转，字形随节拍落版](media/club.gif) |
| **扫描线与余辉** · `retro` | **节奏与排版** · `club` |
| [05　山茶绽放](assets/camellia.metal) | [06　银环雕塑](scripts/sculpture.py) |
| ![山茶花瓣依次展开](media/flower.gif) | ![银环在灯光下交错旋转](media/silver.gif) |
| **着色器与透光** · `Metal` | **三维运动与反射** · `Blender` |

<a id="render"></a>

## 03　渲染第一支短片

在仓库根目录运行。需要 Python 3.9+、FFmpeg 和 ffprobe。FFmpeg 需支持 libx264 和 AAC。建议在独立 Python 环境安装依赖。

```sh
python3 -m pip install -r requirements.txt
python3 scripts/studio.py outputs/first --preset ink
```

打开 `outputs/first/film.mp4` 看成片。想改节奏就编辑工程里的 `assets/film.json`，想换自己的画面就从 [雨夜镜头](scripts/custom.py) 开始。每次渲染请使用新的输出目录。

<details>
<summary><strong>换风格、做竖屏、用自己的音乐</strong></summary>

把 `track.wav` 换成已剪好的音乐路径。`--snap` 会在原切点附近寻找声音重拍，保持总时长。

```sh
python3 scripts/studio.py outputs/hills --preset peaks
python3 scripts/studio.py outputs/crt --preset retro
python3 scripts/studio.py outputs/mv --preset club --size 1080x1920 --seconds 15 --music track.wav --snap
python3 scripts/studio.py outputs/night --spec assets/rain.json
```

</details>

<details>
<summary><strong>制作 Metal 或 Blender 镜头</strong></summary>

山茶需要支持 Metal 的 Mac 和 clang。银环需要可在终端调用的 Blender，另存可编辑的 `shot.blend`。

```sh
python3 scripts/special.py metal outputs/flower
python3 scripts/special.py blender outputs/rings
```

</details>

<a id="library"></a>

## 04　从 1,063 条案例里找方向

匿名参数卡记录类别、时长、画幅和已知工具，附自动提取的题材标签。检索时可以说「找三条 30 秒左右的 Blender 案例」，也可以在本地运行：

```sh
python3 scripts/cases.py Blender --seconds 30 --limit 3
python3 scripts/cases.py 声画同步 --portrait
```

案例库基于公开 CC0 名录整理，提供创作线索，不含第三方原片和工程。上述六个示例均可独立运行。自然语言创作由编程助手完成，命令行负责执行已写好的镜头。

---

[导演笔记](references/direction.md)　 /　 [自定义镜头与卡点](references/start.md)　 /　 [渲染与验片](references/production.md)
