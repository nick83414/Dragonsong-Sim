@echo off
setlocal
pushd "%~dp0" || exit /b 1
if exist "dsr_sim.pck" goto existing
echo Download the original v1.0.7 ZIP from WCGH/Dragonsong-Sim on GitHub (234 MiB).
echo Only the verified dsr_sim.pck will be saved here. Your dsr-sim.pck stays unchanged.
choice /C YN /M "Download"
if errorlevel 2 exit /b 1
if not errorlevel 1 exit /b 1
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem; $z=[IO.Path]::GetTempFileName(); $target=Join-Path (Get-Location) 'dsr_sim.pck'; $tmp=$target+'.'+[guid]::NewGuid().ToString(); try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $ProgressPreference='SilentlyContinue'; Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/WCGH/Dragonsong-Sim/releases/download/v1.0.7/dragonsong-sim-v1.0.7.zip' -OutFile $z; if ((Get-FileHash -LiteralPath $z -Algorithm SHA256).Hash -ne '3ff58f1642adb34d6a2586828c17245493538ff89ee44677e11d614598590a2b') { throw 'ZIP SHA256 mismatch' }; $a=[IO.Compression.ZipFile]::OpenRead($z); try { [IO.Compression.ZipFileExtensions]::ExtractToFile($a.GetEntry('dsr_sim.pck'),$tmp) } finally { $a.Dispose() }; if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ne '241bbf119ccdb3b2588c330e1bd0d42f0cc64ee1589dd18c145126bebf764c2f') { throw 'PCK SHA256 mismatch' }; [IO.File]::Move($tmp,$target) } finally { [IO.File]::Delete($z); [IO.File]::Delete($tmp) }"
if errorlevel 1 goto failed
echo Done. Run Start-ZH.bat.
goto finish
:existing
echo dsr_sim.pck already exists. No changes made.
goto finish
:failed
echo Download failed. See Readme-ZH.txt for manual installation.
pause
exit /b 1
:finish
popd
pause
