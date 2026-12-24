@echo off
rem Arranca el juego. Si el juego se ha actualizado (version.txt ha cambiado), antes lo importa:
rem sin ese paso Godot no conoce los archivos nuevos y el juego no carga.
setlocal
set "ROOT=%~dp0"
set "GODOT=%ROOT%godot\Godot_v4.3-stable_win64.exe"
if not exist "%GODOT%" goto sin_godot
set "WANT=sin-version"
if exist "%ROOT%version.txt" set /p WANT=<"%ROOT%version.txt"
set "HAVE="
if exist "%ROOT%.godot\version_importada.txt" set /p HAVE=<"%ROOT%.godot\version_importada.txt"
if "%WANT%"=="%HAVE%" goto jugar
echo Preparando el juego. Solo pasa la primera vez tras una actualizacion y tarda un poco...
start "" /wait "%GODOT%" --path "%ROOT%." --headless --import
if not exist "%ROOT%.godot" goto jugar
>"%ROOT%.godot\version_importada.txt" echo %WANT%
:jugar
start "" "%GODOT%" --path "%ROOT%."
goto fin
:sin_godot
echo No encuentro Godot en la carpeta godot. Tiene que estar en:
echo %GODOT%
pause
:fin
endlocal
