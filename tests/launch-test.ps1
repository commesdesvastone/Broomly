# Встановлює, запускає Broomly.exe, чекає на вікно «Broomly», закриває і видаляє.
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$setup = Get-ChildItem (Join-Path $root 'dist') -Filter 'BroomlySetup-*.exe' | Sort-Object LastWriteTime | Select-Object -Last 1
$dir = Join-Path $env:LOCALAPPDATA 'Programs\Broomly'
Start-Process $setup.FullName -ArgumentList '/S' -Wait
Start-Process (Join-Path $dir 'Broomly.exe')
$w = $null
for ($i = 0; $i -lt 30 -and -not $w; $i++) { Start-Sleep 1; $w = Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -eq 'Broomly' } }
if ($w) { "OK   window 'Broomly' opened after ${i}s (pid $($w.Id))"; $w.CloseMainWindow() | Out-Null; Start-Sleep 2; if (-not $w.HasExited) { $w.Kill() } } else { 'FAIL window did not open in 30s' }
Start-Process (Join-Path $dir 'uninstall.exe') -ArgumentList '/uninstall', '/S' -Wait
Start-Sleep 4
if (Test-Path $dir) { 'FAIL leftovers' } else { 'OK   uninstalled' }
