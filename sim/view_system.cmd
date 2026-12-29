@echo off
setlocal
pushd "%~dp0.."
if not exist "reports\modelsim\tb_system.wlf" (
    powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\run.ps1 -Only tb_system -Wave tb_system
    if errorlevel 1 goto :fail
)
set "MSBIN=D:\modeltech64_10.6d\win64\vsim.exe"
if not exist "%MSBIN%" set "MSBIN=vsim.exe"
"%MSBIN%" -view reports/modelsim/tb_system.wlf -do sim/view_system.do
if errorlevel 1 goto :fail
popd
exit /b 0
:fail
popd
exit /b 1
