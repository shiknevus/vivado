@echo off
setlocal
pushd "%~dp0"
if not exist library.f (
    echo Use sim\run_modelsim.cmd common in the full project, or extract dist\Y044_common.zip.
    goto :fail
)
if not defined MODELSIM_BIN if exist "D:\modeltech64_10.6d\win64\vsim.exe" set "MODELSIM_BIN=D:\modeltech64_10.6d\win64"
if defined MODELSIM_BIN set "PATH=%MODELSIM_BIN%;%PATH%"
if not exist work (
    vlib work
    if errorlevel 1 goto :fail
)
vlog -sv -timescale 1ns/1ps -work work -f library.f -f tests.f -l compile.log
if errorlevel 1 goto :fail
for /f "usebackq delims=" %%F in ("tests.f") do (
    vsim -batch -t 1ps -onfinish exit -do "run -all; quit -f" -l %%~nF.log work.%%~nF
    if errorlevel 1 goto :fail
    findstr /B /C:"# PASS %%~nF " %%~nF.log >nul
    if errorlevel 1 goto :fail
    findstr /C:"Errors: 0, Warnings: 0" %%~nF.log >nul
    if errorlevel 1 goto :fail
)
echo PASS ModelSim common library
popd
exit /b 0
:fail
popd
exit /b 1
