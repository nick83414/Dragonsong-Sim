@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist dsr-sim.exe goto missing
if not exist dsr-sim.pck goto missing
if not exist DSR-TW-Setup.pck goto missing
if exist dsr-sim-TW.exe goto conflict
if exist dsr-sim-TW.pck goto conflict
if not exist DSR-TW-Setup.exe copy /b /-y dsr-sim.exe DSR-TW-Setup.exe >nul
fc /b dsr-sim.exe DSR-TW-Setup.exe >nul
if errorlevel 1 goto conflict
start "" /wait ".\DSR-TW-Setup.exe" --headless
if errorlevel 1 goto failed
if not exist dsr-sim-TW.pck goto failed
copy /b /-y dsr-sim.exe dsr-sim-TW.exe >nul
if errorlevel 1 goto failed
echo Ready. Open dsr-sim-TW.exe to play.
pause
popd
exit /b 0
:missing
echo Extract this ZIP next to dsr-sim.exe and dsr-sim.pck.
goto stop
:conflict
echo Move existing dsr-sim-TW files or mismatched DSR-TW-Setup.exe aside first.
goto stop
:failed
echo Check original v1.1 files, disk space and folder permissions.
:stop
pause
popd
exit /b 1
