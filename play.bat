@echo off
setlocal
cd /d "%~dp0"
if defined GODOT_EXE if exist "%GODOT_EXE%" goto launch
set "GODOT_EXE=%USERPROFILE%\Desktop\Godot_v4.7.1-stable_win64.exe"
if exist "%GODOT_EXE%" goto launch
where godot >nul 2>nul
if not errorlevel 1 (
  set "GODOT_EXE=godot"
  goto launch
)
echo Godot 4.7.1 bulunamadi. GODOT_EXE ortam degiskenini motor yoluna ayarlayin.
pause
exit /b 1
:launch
"%GODOT_EXE%" --path "%CD%"
