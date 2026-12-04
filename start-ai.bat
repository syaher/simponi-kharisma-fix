@echo off
setlocal
cd /d "%~dp0"
title Simponi Kharisma AI

set "HEADLESS="
if /i "%~1"=="--headless" set "HEADLESS=1"

set "PORT=8765"
set "TAILSCALE=%ProgramFiles%\Tailscale\tailscale.exe"
set "PHONE_URL=https://server-rizquna.tailb3909d.ts.net:8443/"

if not exist ".env" (
  echo File .env tidak ditemukan. Lengkapi konfigurasi Supabase dan AI terlebih dahulu.
  if not defined HEADLESS pause
  exit /b 1
)

where node >nul 2>nul
if errorlevel 1 (
  echo Node.js tidak ditemukan di PATH.
  if not defined HEADLESS pause
  exit /b 1
)

where npm.cmd >nul 2>nul
if errorlevel 1 (
  echo npm.cmd tidak ditemukan di PATH.
  if not defined HEADLESS pause
  exit /b 1
)

if not exist "%TAILSCALE%" (
  set "TAILSCALE="
  for /f "delims=" %%T in ('where tailscale 2^>nul') do if not defined TAILSCALE set "TAILSCALE=%%T"
)
if not defined TAILSCALE (
  echo Tailscale tidak ditemukan. Pastikan aplikasi Tailscale terpasang.
  if not defined HEADLESS pause
  exit /b 1
)

"%TAILSCALE%" ip -4 >nul 2>nul
if errorlevel 1 (
  echo Tailscale belum tersambung di komputer ini. Sambungkan dahulu, lalu jalankan lagi.
  if not defined HEADLESS pause
  exit /b 1
)

call :ai_server_running
if errorlevel 1 (
  call :port_is_free
  if errorlevel 1 (
    echo Port %PORT% sedang dipakai proses lain. Tidak aman untuk meneruskan.
    if not defined HEADLESS pause
    exit /b 1
  )

  if defined HEADLESS (
    echo Menjalankan Netlify Dev tanpa jendela console.
    start "" /b cmd /k "npm.cmd run dev:ai"
  ) else (
    echo Menjalankan Netlify Dev. Jendela server akan dibuka dalam keadaan diminimalkan.
    start "Simponi Kharisma AI - Netlify Dev" /min cmd /k "npm.cmd run dev:ai"
  )
)

echo Menunggu Netlify Dev siap di http://localhost:%PORT% ...
for /L %%I in (1,1,30) do (
  powershell.exe -NoProfile -Command "$client = New-Object Net.Sockets.TcpClient; try { $client.Connect('127.0.0.1', %PORT%); if ($client.Connected) { exit 0 } } catch { } finally { $client.Close() }; exit 1" >nul 2>nul
  if not errorlevel 1 goto :server_ready
  timeout /t 2 /nobreak >nul
)

echo Netlify Dev belum siap setelah 60 detik. Periksa jendela server.
if not defined HEADLESS pause
exit /b 1

:server_ready
echo Mengaktifkan akses privat Tailscale HTTPS pada port 8443...
"%TAILSCALE%" serve --bg --https=8443 --yes %PORT%
if errorlevel 1 (
  echo Gagal menyiapkan Tailscale Serve. Server lokal tetap berjalan.
  if not defined HEADLESS pause
  exit /b 1
)

echo.
echo Simponi Kharisma siap di http://localhost:%PORT%
echo Untuk tes di HP yang tersambung ke tailnet, buka:
echo %PHONE_URL%
echo Biarkan komputer dan Tailscale tetap menyala.
if not defined HEADLESS pause
exit /b 0

:ai_server_running
powershell.exe -NoProfile -Command "$root = (Get-Location).Path; $ids = @(Get-NetTCPConnection -LocalPort %PORT% -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique); foreach ($id in $ids) { $process = Get-CimInstance Win32_Process -Filter ('ProcessId = ' + $id); if ($process.CommandLine -and $process.CommandLine.IndexOf($root, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and $process.CommandLine -match 'netlify-cli.*dev.*%PORT%') { exit 0 } }; exit 1" >nul 2>nul
exit /b %ERRORLEVEL%

:port_is_free
powershell.exe -NoProfile -Command "if (Get-NetTCPConnection -LocalPort %PORT% -State Listen -ErrorAction SilentlyContinue) { exit 1 } else { exit 0 }" >nul 2>nul
exit /b %ERRORLEVEL%
