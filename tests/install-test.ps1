# Перевірка: тихе встановлення → перевірка файлів/ярликів/реєстру → тихе видалення → перевірка, що нічого не лишилось.
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$setup = Get-ChildItem (Join-Path $root 'dist') -Filter 'BroomlySetup-*.exe' | Sort-Object LastWriteTime | Select-Object -Last 1
$dir = Join-Path $env:LOCALAPPDATA 'Programs\Broomly'
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Broomly'
$start = Join-Path ([Environment]::GetFolderPath('Programs')) 'Broomly.lnk'
$desk = Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'Broomly.lnk'
$log = Join-Path $root 'tests\install-test.log'
$out = @()
function Check($name, $ok) { $script:out += ('{0} {1}' -f $(if ($ok) { 'OK  ' } else { 'FAIL' }), $name) }

$p = Start-Process $setup.FullName -ArgumentList '/S' -Wait -PassThru
Check "setup exit code $($p.ExitCode)" ($p.ExitCode -eq 0)
Check 'Broomly.exe' (Test-Path (Join-Path $dir 'Broomly.exe'))
Check 'uninstall.exe' (Test-Path (Join-Path $dir 'uninstall.exe'))
Check 'app\broomly.ps1' (Test-Path (Join-Path $dir 'app\broomly.ps1'))
Check 'app\analysis.ps1' (Test-Path (Join-Path $dir 'app\analysis.ps1'))
Check 'Start Menu shortcut' (Test-Path $start)
Check 'Desktop shortcut' (Test-Path $desk)
$k = Get-ItemProperty $key -ErrorAction SilentlyContinue
Check "registry: $($k.DisplayName) $($k.DisplayVersion) $($k.EstimatedSize)KB" ($k.DisplayName -eq 'Broomly')
if (Test-Path $start) { $l = (New-Object -ComObject WScript.Shell).CreateShortcut($start); Check "shortcut target $($l.TargetPath)" ($l.TargetPath -eq (Join-Path $dir 'Broomly.exe')) }

$p = Start-Process (Join-Path $dir 'uninstall.exe') -ArgumentList '/uninstall', '/S' -Wait -PassThru
Check "uninstall exit code $($p.ExitCode)" ($p.ExitCode -eq 0)
Start-Sleep -Seconds 5
Check 'install dir removed' (-not (Test-Path $dir))
Check 'Start Menu shortcut removed' (-not (Test-Path $start))
Check 'Desktop shortcut removed' (-not (Test-Path $desk))
Check 'registry key removed' (-not (Test-Path $key))

$out | Set-Content $log -Encoding UTF8
$out
