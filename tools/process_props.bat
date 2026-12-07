@echo off
REM Trellis GLB'lerini isler ve SADECE assets/props klasorunu GitHub'a gonderir.
set BLENDER=blender
where %BLENDER% >nul 2>nul || set BLENDER="C:\Program Files\Blender Foundation\Blender 4.5\blender.exe"
where git >nul 2>nul || for /d %%d in ("%LOCALAPPDATA%\GitHubDesktop\app-*") do set "PATH=%%d\resources\app\git\cmd;%PATH%"
cd /d "%~dp0.."
%BLENDER% -b -P tools\process_props.py -- %*
echo.
echo === GitHub'a gonderiliyor (sadece assets/props) ===
git pull --no-edit
git add assets/props
git commit -m "props: Trellis modelleri islendi" -- assets/props
git push
pause
