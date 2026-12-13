@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul
set "PYTHONUTF8=1"
set "PYTHONIOENCODING=utf-8"
pushd "%~dp0" || exit /b 1
echo Astra 6.3  /  Windows
set "STATUS=1"
set "PYRUN="
where py.exe >nul 2>&1
if not errorlevel 1 (
  py -3 -c "import sys;sys.exit(sys.version_info[:2] < (3,9))" >nul 2>&1
  if not errorlevel 1 set "PYRUN=py -3"
)
if defined PYRUN goto launch
where python.exe >nul 2>&1
if not errorlevel 1 (
  python -c "import sys;sys.exit(sys.version_info[:2] < (3,9))" >nul 2>&1
  if not errorlevel 1 set "PYRUN=python"
)
if defined PYRUN goto launch
echo Python 3.9+ required. Install Python, then restart this launcher.
echo winget install --id Python.Python.3.12 -e
goto done
:launch
%PYRUN% -X utf8 start.py --setup --menu
set "STATUS=%ERRORLEVEL%"
:done
popd
if not defined ASTRA_NONINTERACTIVE pause
exit /b %STATUS%
