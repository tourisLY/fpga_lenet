@echo off
cd /d "%~dp0"
"C:\A-User-Tool\MiniConda\MiniConda\envs\hdl\python.exe" "%~dp0lenet_send_gui.py"
if errorlevel 1 pause
