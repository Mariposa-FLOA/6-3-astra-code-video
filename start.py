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
if os.name=='nt':
    os.environ['PYTHONUTF8']='1'
    for stream in (sys.stdout,sys.stderr):
        stream.reconfigure(encoding='utf-8',errors='replace')
    for directory in (ROOT/'tools'/'ffmpeg'/'bin',ROOT/'tools'/'bin'):
        if all((directory/f'{name}.exe').is_file() for name in ('ffmpeg','ffprobe')):
            os.environ['PATH']=str(directory)+os.pathsep+os.environ.get('PATH','')
            break
if sys.version_info < (3, 9):
    sys.exit('请使用 Python 3.9 或更高版本。')
if '--help' in args or '-h' in args:
    print("""python start.py --menu       选择画面、画幅、清晰度及音乐
python start.py --doctor     检查 Python、Pillow、FFmpeg 和编码器
python start.py --setup      按需创建 .venv、安装 Pillow 并试渲
python start.py              自动选择空目录并制作带声样片
python start.py --preset peaks --size 540x720 --seconds 5
python start.py --out "我的短片" --preset club --music music.wav --snap
python start.py --preset vj --vj 0.8
python start.py --list       展示通用路线
可传递 studio.py 的选项。输出目录用 --out 指定。""")
    sys.exit()
print('Python', sys.version.split()[0],flush=True)
for tool in ('ffmpeg','ffprobe'):
    if not shutil.which(tool):
        if os.name=='nt':
            print('可在终端执行 winget install --id Gyan.FFmpeg -e ，或将 ffmpeg.exe 和 ffprobe.exe 放在 tools\\ffmpeg\\bin 中。')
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
if '--menu' in args:
    def choose(title,options):
        print('\n'+title)
        for number,(label,_) in enumerate(options,1):
            print(f'  {number}  {label}')
        while True:
            try:
                answer=input('输入编号，回车选第一项，Q 退出 > ').strip().lower() or '1'
            except (EOFError,KeyboardInterrupt):
                sys.exit('已取消。')
            if answer=='q':
                sys.exit()
            if answer in [str(i) for i in range(1,len(options)+1)]:
                return options[int(answer)-1][1]
            print('编号无效，请重选。')
    options=[('朱砂折扇','ink'),('雾岭飞鸟','peaks'),('复古示波','retro'),('黑胶动字','club'),('月冕 VJ · 跟随音乐','vj')]
    if (ROOT/'timeline.json').exists():
        options.insert(0,('按当前工程分镜重新渲染（沿用原尺寸、原时长和音轨）','current'))
    preset=choose('01 / 选择样片',options)
    if preset=='current':
        args=['--music',str(ROOT/'score.wav')] if (ROOT/'score.wav').exists() else []
    else:
        portrait=choose('02 / 选择画幅',[('横屏 16:9',False),('竖屏 9:16',True),('竖屏 3:4','3:4')])
        width=choose('03 / 选择清晰度',[('快速试镜',960),('全高清',1920),('超高清 · 渲染时间更长',3840)])
        height=width*9//16
        if portrait:
            width,height=(height,width) if portrait is True else (width*3//4,width)
        music=input('04 / 回车使用合成节拍，或输入带引号的本地音乐路径（至少 8 秒） > ').strip().strip('"')
        args=['--preset',preset,'--size',f'{width}x{height}']
        if music:
            args+=['--music',music,'--snap']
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
status = subprocess.call([str(python),str(ROOT/'scripts'/'studio.py'),str(out),*args])
if status==0 and '--menu' in sys.argv and os.name=='nt' and not os.environ.get('ASTRA_NONINTERACTIVE'):
    os.startfile(str(out.resolve()))
sys.exit(status)
