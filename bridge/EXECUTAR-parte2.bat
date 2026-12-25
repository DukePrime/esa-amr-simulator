@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0plcsim-ponte-parte2.ps1"
echo.
echo Terminou. Pode fechar esta janela.
pause
