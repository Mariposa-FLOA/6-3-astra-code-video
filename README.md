![6.3 Astra 代码视频 · Code Video](media/astra.svg)

<p align="center">
  <a href="#windows">Windows 双击运行</a>　 ·　 <a href="#start"><strong>安装 Skill</strong></a>　 ·　 <a href="#gallery">样片画廊</a>　 ·　 <a href="#render">本地渲染</a>　 ·　 <a href="#library">案例库</a>
</p>

**说出你想拍的画面，让 Codex 写出镜头。** 你可以从一句话、一段音乐或一张分镜开始。成片之外，你还能拿到分镜表、独立音轨和可以继续修改的代码。

> 雨夜的重庆，江面上全是橙色的灯。镜头慢慢拉远，才发现整座城倒映在一只香水瓶上。拍成 15 秒的老港片，不要人物。先给我看两秒转场。

<a id="windows"></a>

## Windows　解压后双击启动

**[下载完整 ZIP](https://github.com/Mariposa-FLOA/6-3-astra-code-video/archive/refs/heads/main.zip)**　·　[查看 Windows 测试结果](https://github.com/Mariposa-FLOA/6-3-astra-code-video/actions/workflows/windows.yml)

1. **全部解压**到可写目录，打开包含 `SKILL.md` 的文件夹，双击 **`Start-Windows.cmd`**。无需以管理员身份运行。
2. **按编号选择**样片、画幅和清晰度。第一次建议直接按四次回车，使用默认横屏试镜和合成节拍。也可以在最后一步粘贴至少 8 秒的本地音乐路径。
3. **打开成片**。验片通过后自动打开工程目录，双击 `film.mp4` 播放。再次运行会创建新目录，保留原片。
4. **二次改剪**。打开生成的工程，编辑 `assets/film.json` 后双击工程内的 `Start-Windows.cmd`，选择第一项，沿用工程尺寸和音轨重新渲染。转移工程请复制代码与素材，跳过 `.venv`，首次启动会在新位置重建环境。

<details>
<summary><strong>第一次运行缺 Python 或 FFmpeg？</strong></summary>

在 Windows 终端只运行缺少项对应的命令。安装完成后关闭终端，再次双击启动器。

```powershell
winget install --id Python.Python.3.12 -e
winget install --id Gyan.FFmpeg -e
```

没有 WinGet 时，可手动安装 Python 3.9+，勾选加入 PATH。也可以把可信的 FFmpeg 完整版中的 `ffmpeg.exe` 和 `ffprobe.exe` 一起放到仓库下的 `tools\ffmpeg\bin\`，启动器会自动识别。首次安装 Pillow 需要联网。若使用嵌入版 Python 或系统禁止创建虚拟环境，请换用完整的 Python 安装版。系统依赖不会静默安装。

</details>

双击菜单提供五种通用样片，支持 16:9、9:16 和 3:4。想按自己的创意制作，请使用下方的 Codex 入口。Blender 银环需要另装 Blender，Metal 山茶仅适用于 Mac。

<a id="start"></a>

## 01　把这句话发给 Codex

```text
请安装这个 Skill，按 README 检查依赖，用 start.py 跑通第一支带声样片。
验片后给我成片和可编辑工程的位置。
https://github.com/Mariposa-FLOA/6-3-astra-code-video
```

安装后新开对话，输入 `$6-3-astra-code-video`，接着说你想拍什么。**不必先选模板**，助手可以为新题材编写新场景。

<details>
<summary><strong>手动安装</strong>　·　终端或 ZIP</summary>

若已安装同名 Skill，请先检查版本。

Windows PowerShell（已安装 Git）

```powershell
git clone https://github.com/Mariposa-FLOA/6-3-astra-code-video.git "$HOME\.codex\skills\6-3-astra-code-video"
```

macOS / Linux

```sh
git clone https://github.com/Mariposa-FLOA/6-3-astra-code-video.git "$HOME/.codex/skills/6-3-astra-code-video"
```

也可以 [下载 ZIP](https://github.com/Mariposa-FLOA/6-3-astra-code-video/archive/refs/heads/main.zip)，解压后把含 `SKILL.md` 的文件夹改名为 `6-3-astra-code-video`，放进 Codex 的 skills 目录。

</details>

<a id="gallery"></a>

## 02　月冕 / VJ

同一只蓝蝶，两个版本。左边是可在 Windows、Mac、Linux 上运行的平面动画，右边是 Mac 专用的 30 秒 Metal 渲染节选。

| 轻量版 · 8 秒 | Metal 版 · 30 秒 |
| :--- | :--- |
| ![蝶翼与波普印刷](media/pulse.gif) | ![王冠、蓝蝶与霓虹灯廊](media/moon.gif) |
| [改分镜](assets/vj.json) | [改着色器](assets/moon.metal) |

**Windows** 双击 `Start-Windows.cmd` 选第 **5** 项，或者将以下命令的 `python3` 换成 `py -3`。没有歌曲也能生成带声样片。

```sh
python3 start.py --setup --preset vj
```

**Mac 高细节版** 需要 Apple GPU 与 clang。使用下方命令生成独立工程。

```sh
python3 start.py --setup --doctor
.venv/bin/python scripts/moon.py outputs/moon
```

请使用自己有权使用的音乐。换歌时直接给出本地音频路径，程序离线分析并导出可编辑的 `beat-map.csv`。普通预设也能加 `--vj 0.7`。详见 [音乐卡点与改剪](references/vj.md)。

### 更多镜头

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

**第一次用**　需要 Python 3.9 或更新版本，以及命令行可以找到的 FFmpeg 和 ffprobe。请选支持 libx264 和 AAC 的 FFmpeg 完整版。进入仓库根目录，按系统复制一条命令。

**macOS / Linux**

```sh
python3 start.py --setup
```

**Windows PowerShell**

```powershell
py -3 start.py --setup
```

首次运行会检查编码器，在仓库内创建独立的 `.venv`，按需联网安装 Pillow，随后生成一支 8 秒带声短片。基础路线不需要 Blender、独立显卡或模型 API 密钥。

**第二次用**　直接运行 `python3 start.py`。脚本自动使用已准备好的环境，按 `outputs/first`、`outputs/first-02` 依次保存，不覆盖已有作品。Windows 将下列命令中的 `python3` 换成 `py -3`。

| 想做什么 | 打开哪个文件 |
| :--- | :--- |
| 播放成片、快速检查镜头 | `film.mp4`、`sheet.jpg` |
| 改每个镜头的时长、颜色和顺序 | `assets/film.json` |
| 改画面或重新混音 | `scripts/custom.py`、`score.wav` |

想保留原音轨并调整分镜？编辑第一支样片的分镜文件后，在仓库根目录执行下方命令。定制场景代码请在生成的工程目录里运行该工程自己的 `scripts/studio.py`。

```sh
python3 start.py --spec outputs/first/assets/film.json --music outputs/first/score.wav
```

<details>
<summary><strong>环境检查与常见问题</strong></summary>

- 运行 `python3 start.py --doctor` 只检查基础环境。若系统没有 python3，请先安装 Python。Linux 若无法创建虚拟环境，请安装对应的 python3-venv。
- 找不到 ffmpeg 或 ffprobe 时，先安装 FFmpeg 并把两个程序所在目录加入 PATH，重开终端。已安装 Homebrew 的 Mac 可用 `brew install ffmpeg`。
- 音乐短于成片时脚本会提示可用时长，用 `--seconds` 缩短或换一段音乐。路径带空格请加双引号。
- 运行 `python3 start.py --help` 查看参数。想验证改剪与防覆盖行为，可运行 `python3 tests/smoke.py`。
- 下面的专项脚本需使用带 Pillow 的 Python。可先在 macOS / Linux 执行 `source .venv/bin/activate`，或在 Windows 使用 `.venv\Scripts\python.exe` 代替 python3。

</details>

<details>
<summary><strong>换风格、做竖屏、用自己的音乐</strong></summary>

把 `track.wav` 换成已剪好的音乐路径。`--snap` 会在原切点附近寻找声音重拍，保持总时长。

```sh
python3 start.py --out outputs/hills --preset peaks
python3 start.py --out outputs/crt --preset retro
python3 start.py --out outputs/mv --preset club --size 1080x1920 --seconds 15 --music track.wav --snap
python3 start.py --out outputs/night --spec assets/rain.json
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

案例库基于公开 CC0 名录整理，提供创作线索，不含第三方原片和工程。上述示例均可独立运行。自然语言创作由编程助手完成，命令行负责执行已写好的镜头。

---

[导演笔记](references/direction.md)　 /　 [自定义镜头与卡点](references/start.md)　 /　 [渲染与验片](references/production.md)
