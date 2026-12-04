@echo off
setlocal
cd /d "%~dp0"
title Stop Simponi Kharisma AI

set "PORT=8765"
set "TAILSCALE=%ProgramFiles%\Tailscale\tailscale.exe"

if not exist "%TAILSCALE%" (
  set "TAILSCALE="
  for /f "delims=" %%T in ('where tailscale 2^>nul') do if not defined TAILSCALE set "TAILSCALE=%%T"
)

if defined TAILSCALE (
  echo Menonaktifkan hanya Tailscale Serve HTTPS port 8443...
  "%TAILSCALE%" serve --yes --https=8443 off
  if errorlevel 1 echo Catatan: rute 8443 tidak dapat diubah. Rute Tailscale lain tidak disentuh.
) else (
  echo Tailscale tidak ditemukan; tidak dapat mengubah rute Serve 8443.
)

echo Menghentikan listener Netlify Dev Simponi pada port %PORT%...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$root = (Get-Location).Path; $all = @(Get-CimInstance Win32_Process); $ids = @(Get-NetTCPConnection -LocalPort %PORT% -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique); $targets = @(); foreach ($id in $ids) { $process = $all | Where-Object { $_.ProcessId -eq $id } | Select-Object -First 1; if ($process.CommandLine -and $process.CommandLine.IndexOf($root, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and $process.CommandLine -match 'netlify-cli.*dev.*%PORT%') { $targets += [int]$process.ProcessId; $parent = $all | Where-Object { $_.ProcessId -eq $process.ParentProcessId } | Select-Object -First 1; if ($parent -and $parent.Name -eq 'cmd.exe' -and $parent.CommandLine -match 'npm.cmd run dev:ai') { $targets += [int]$parent.ProcessId } } }; $targets = @($targets | Select-Object -Unique); if ($targets.Count -eq 0) { Write-Output 'Listener Netlify Dev Simponi tidak ditemukan; tidak ada proses lain yang dihentikan.'; exit 0 }; foreach ($target in $targets) { Stop-Process -Id $target -Force -ErrorAction Stop; Write-Output ('Dihentikan PID ' + $target) }"
if errorlevel 1 (
  echo Gagal menghentikan proses Netlify Dev. Periksa izin dan proses pada port %PORT%.
  pause
  exit /b 1
)

echo Selesai. Rute HTTPS utama dan Tailscale port 5173/3003 tidak diubah.
pause
exit /b 0
