@echo off
cd /d C:\jilbert_burgers
start "" node serve.js
timeout /t 2 >nul
start "" http://127.0.0.1:8787/admin
exit /b 0
