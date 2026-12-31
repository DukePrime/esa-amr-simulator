@echo off
REM ESA Academy - corretor da L01. Nao baixa nada; usa so o DB_Aluno_Teste na instancia AMR_Test.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0corrigir_L01.ps1"
pause
