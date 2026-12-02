@echo off
REM Fragman editoru: tarayicida acilir. Bu pencere acik kaldigi surece calisir.
cd /d "%~dp0"
python editor_server.py
if errorlevel 1 pause
