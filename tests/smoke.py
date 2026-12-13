"""Local end-to-end regression tests. No network or specialist hardware needed."""
import os, sys
if os.name=='nt':
    os.environ['PYTHONUTF8']='1'
    for stream in (sys.stdout,sys.stderr):
        stream.reconfigure(encoding='utf-8',errors='replace')
import json
import subprocess
import sys
import tempfile
from pathlib import Path

base = Path(__file__).resolve().parents[1]
python=base/'.venv'/('Scripts/python.exe' if os.name=='nt' else 'bin/python')
if not python.is_file():python=Path(sys.executable)
with tempfile.TemporaryDirectory(prefix='Astra 试镜 ') as tmp:
    work = Path(tmp)
    def run(script, *args, fail=False):
        result = subprocess.run([str(python), str(script), *map(str,args)], cwd=work,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        log=result.stdout.decode('utf8',errors='replace')
        if (result.returncode != 0) != fail or 'Traceback' in log:
            raise RuntimeError(log)
        if not fail and 'PASS ' not in log:
            raise RuntimeError(log)
    launch=base/'start.py'
    run(launch,'--seconds','2','--size','320x180')
    first=work/'outputs/first'
    assert all((first/name).is_file() for name in ('start.py','Start-Windows.cmd','requirements.txt'))
    original=(first/'film.mp4').read_bytes()
    run(launch,'--size','180×320','--seconds','1','--preset','retro','--music',first/'score.wav','--snap')
    second=work/'outputs/first-02'
    assert json.loads((second/'timeline.json').read_text(encoding='utf8'))['size']==[180,320]
    run(launch,'--out',first,fail=True)
    assert (first/'film.mp4').read_bytes()==original
    run(launch,'--out','短歌','--music',first/'score.wav','--seconds','4',fail=True)
    assert not (work/'短歌').exists()
    run(launch,'--size','wrong',fail=True)
    run(launch,'--music','missing.wav',fail=True)
    for key in ('ink','club','retro','peaks'):
        run(second/'start.py','--out',key,'--preset',key,'--seconds','1','--size','320x180')
        assert json.loads((work/key/'timeline.json').read_text(encoding='utf8'))['shots'][0]['scene']==dict(ink='tide',club='press',retro='trace',peaks='mist')[key]
    run(first/'scripts/studio.py','自由 创作','--spec',first/'assets/rain.json','--size','180x320')
    print('PASS: 7 renders, 4 rejected inputs, original file preserved')
