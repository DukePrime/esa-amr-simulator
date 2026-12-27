@echo off
rem Abre o projeto ESA prova com o Godot de Ferramentas\Godot (caminhos relativos a este .bat)
set "RAIZ=%~dp0"
"%RAIZ%..\..\Ferramentas\Godot\Godot_v4.8-stable_win64.exe" --path "%RAIZ%."
