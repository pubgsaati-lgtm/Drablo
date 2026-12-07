@echo off
REM Trellis GLB'lerini isler. Blender yolu farkliysa BLENDER degiskenini duzenle.
set BLENDER=blender
where %BLENDER% >nul 2>nul || set BLENDER="C:\Program Files\Blender Foundation\Blender 4.5\blender.exe"
cd /d "%~dp0.."
%BLENDER% -b -P tools\process_props.py -- %*
pause
