@echo off
cd /d "%~dp0"
echo === publicar-tasa.bat ===
echo Carpeta: %CD%
echo.

if not exist "assets\menu.json" goto :sinmenu

set "TASA="
for /f "tokens=*" %%L in ('findstr /c:"tasa_bcv" "assets\menu.json"') do set "TASA=%%L"
if "%TASA%"=="" goto :sintasa

echo Tasa encontrada: %TASA%
echo.

git diff --quiet -- assets/menu.json admin.html
if not errorlevel 1 goto :sincambios

echo [1/3] git add assets/menu.json admin.html
git add -- assets/menu.json
if exist "admin.html" git add -- admin.html
if errorlevel 1 goto :err

echo [2/3] git commit
git commit -m "publicar: tasa + menu.json + admin"
if errorlevel 1 goto :err

echo [3/3] git push origin main
git push origin main
if errorlevel 1 goto :err

echo.
echo === LISTO: menu.json y admin.html publicados en GitHub ===
echo.
git status --porcelain
goto :fin

:sinmenu
echo ERROR: no existe assets\menu.json
goto :fin
:sintasa
echo ERROR: no se encontro tasa_bcv en assets\menu.json
goto :fin
:sincambios
echo Sin cambios en assets/menu.json ni admin.html. No se hace commit ni push.
goto :fin
:err
echo.
echo ERROR: fallo un paso de git. Revisa el mensaje de arriba.
goto :fin

:fin
echo.
pause
