@echo off
setlocal
pushd "%~dp0.."
if "%~1"=="" goto :suite
if /I "%~1"=="all" goto :suite
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\run.ps1 -Group "%~1"
if errorlevel 1 goto :fail
goto :done
:suite
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\run.ps1 -Wave tb_system
if errorlevel 1 goto :fail
if /I not "%~1"=="all" goto :done
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\run.ps1 -Long
if errorlevel 1 goto :fail
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\ip\run.ps1
if errorlevel 1 goto :fail
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\ip\run_mapped.ps1
if errorlevel 1 goto :fail
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\ip\run_ps.ps1
if errorlevel 1 goto :fail
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sim\run_vivado_do.ps1
if errorlevel 1 goto :fail
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File sw\tests\run.ps1
if errorlevel 1 goto :fail
python.exe scripts\check_wave.py
if errorlevel 1 goto :fail
python.exe sw\decode_capture.py reports\modelsim\fault_dump.hex --out reports\example --check-example
if errorlevel 1 goto :fail
python.exe scripts\verify.py
if errorlevel 1 goto :fail
python.exe scripts\report.py
if errorlevel 1 goto :fail
:done
echo ModelSim checks passed. See reports\modelsim
popd
exit /b 0
:fail
echo Verification failed. Check reports\modelsim
popd
exit /b 1
