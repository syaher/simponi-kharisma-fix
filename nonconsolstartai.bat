@echo off
setlocal
cd /d "%~dp0"

>> "%~dp0start-ai.log" echo.
>> "%~dp0start-ai.log" echo ==== Starting Simponi Kharisma AI: %DATE% %TIME% ====
powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command "$ErrorActionPreference = 'Stop'; $root = (Get-Location).Path; $scriptPath = Join-Path $root 'start-ai.bat'; $logPath = Join-Path $root 'start-ai.log'; $quote = [char]34; $commandLine = '/c call ' + $quote + $scriptPath + $quote + ' --headless >> ' + $quote + $logPath + $quote + ' 2>&1'; Start-Process -FilePath $env:ComSpec -ArgumentList $commandLine -WorkingDirectory $root -WindowStyle Hidden" >> "%~dp0start-ai.log" 2>&1
if errorlevel 1 exit /b 1
exit /b 0
