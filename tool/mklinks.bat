@echo off
setlocal
cd /d "%~dp0.." || exit /b 1
if not exist "syn\src\" mkdir "syn\src" || exit /b 1
for %%D in (rtl ip sim xdc) do (
    if not exist "%%D\" (
        echo Missing directory: %%D
        exit /b 1
    )
    if not exist "syn\src\%%D\" (
        mklink /J "syn\src\%%D" "%CD%\%%D" || exit /b 1
    )
)
echo Ready: syn\Y006\Y006.xpr
