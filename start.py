"""Run from any directory. Only --setup creates an environment or installs Pillow."""
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
ENV = ROOT / '.venv'
PY = ENV / ('Scripts/python.exe' if os.name == 'nt' else 'bin/python')
args = sys.argv[1:]
if sys.version_info < (3, 9):
    sys.exit('请使用 Python 3.9 或更高版本。')
if '--help' in args or '-h' in args:
    print("""python start.py --doctor     检查 Python、Pillow、FFmpeg 和编码器
python start.py --setup      按需创建 .venv、安装 Pillow 并试渲
python start.py              自动选择空目录并制作带声样片
python start.py --preset peaks --size 540x720 --seconds 5
python start.py --out "我的短片" --preset club --music music.wav --snap
python start.py --list       展示通用路线
可传递 studio.py 的选项。输出目录用 --out 指定。""")
    sys.exit()
print('Python', sys.version.split()[0],flush=True)
for tool in ('ffmpeg','ffprobe'):
    if not shutil.which(tool):
        sys.exit('找不到 '+tool+'。请安装包含 ffmpeg 和 ffprobe 的 FFmpeg 并加入 PATH，重开终端再试。')
    print(tool,shutil.which(tool),flush=True)
enc = subprocess.run(['ffmpeg','-hide_banner','-encoders'],capture_output=True)
names = {r.split()[1] for r in enc.stdout.splitlines() if len(r.split())>=2}
if not {b'libx264',b'aac'} <= names:
    sys.exit('当前 FFmpeg 缺少 libx264 或 AAC 编码器，请安装完整版。')
print('libx264 + AAC OK',flush=True)
def ready(python):
    return subprocess.run([str(python),'-c','from PIL import Image;print("Pillow", Image.__version__);Image.Resampling.LANCZOS'],stderr=subprocess.DEVNULL).returncode==0
python = PY if PY.is_file() else Path(sys.executable)
if '--setup' in args:
    args.remove('--setup')
    if not PY.is_file():
        subprocess.run([sys.executable,'-m','venv',str(ENV)],check=True)
    python = PY
    if not ready(python):
        subprocess.run([str(PY),'-m','pip','install','-r',str(ROOT/'requirements.txt')],check=True)
if not ready(python):
    sys.exit('缺少 Pillow 9.1+。请使用同一 Python 运行 start.py --setup，首次安装需要联网。')
if '--doctor' in args:
    print('基础环境可用。Metal 和 Blender 为可选项。')
    sys.exit()
out = Path('outputs/first')
if '--out' in args:
    i=args.index('--out')
    if i+1>=len(args):sys.exit('--out 后需要新目录名。')
    out=Path(args[i+1])
    del args[i:i+2]
else:
    i=1
    while out.exists():
        i+=1
        out=Path('outputs')/('first-%02d'%i)
sys.exit(subprocess.call([str(python),str(ROOT/'scripts'/'studio.py'),str(out),*args]))
