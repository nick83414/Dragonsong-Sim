@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist "dsr-sim.exe" goto missing
if not exist "dsr_sim.pck" if not exist "dsr-sim.pck" goto missing
if not exist "dsr-zh-v3.pck" goto missing
if not exist "dsr-zh-v3.exe" (
    copy /b /-y "dsr-sim.exe" "dsr-zh-v3.exe" >nul
    if errorlevel 1 goto failed
)
fc /b "dsr-sim.exe" "dsr-zh-v3.exe" >nul
if errorlevel 1 goto mismatch
start "" /wait ".\dsr-zh-v3.exe"
if errorlevel 1 goto failed
popd
exit /b 0
:missing
echo Put Start-ZH.bat and dsr-zh-v3.pck next to dsr-sim.exe and dsr-sim.pck.
goto stop
:mismatch
echo Existing dsr-zh-v3.exe differs from dsr-sim.exe. Move it aside and try again.
goto stop
:failed
echo Check folder permissions and "%APPDATA%\DSR Sim zh-TW\logs\godot.log".
:stop
pause
popd
exit /b 1
