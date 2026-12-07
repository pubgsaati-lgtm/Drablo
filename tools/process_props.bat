@echo off
REM Trellis GLB'lerini isler ve islenmis proplari GitHub'a gonderir.
set BLENDER=blender
where %BLENDER% >nul 2>nul || set BLENDER="C:\Program Files\Blender Foundation\Blender 4.5\blender.exe"
cd /d "%~dp0.."
%BLENDER% -b -P tools\process_props.py -- %*
echo.
echo === GitHub'a gonderiliyor ===
git add assets/props
git commit -m "props: Trellis modelleri islendi"
git push
pause
