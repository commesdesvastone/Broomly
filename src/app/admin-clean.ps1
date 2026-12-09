# Broomly: глибоке чищення Windows. Запускається з правами адміністратора з вкладки «Система».
param([switch]$WinSxS, [switch]$UpdateCache, [switch]$DeliveryOpt, [switch]$WinTemp, [switch]$Hiber)

[Console]::OutputEncoding = [Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = 'Broomly — глибоке чищення Windows'
$before = (Get-PSDrive ($env:SystemDrive.TrimEnd(':'))).Free
function Say($t) { Write-Host ''; Write-Host "▸ $t" -ForegroundColor Cyan }

if ($UpdateCache) {
    Say 'Кеш оновлень Windows'
    Stop-Service wuauserv, bits -Force -ErrorAction SilentlyContinue
    Get-ChildItem "$env:WINDIR\SoftwareDistribution\Download" -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    Start-Service wuauserv, bits -ErrorAction SilentlyContinue
    Write-Host '  готово'
}
if ($DeliveryOpt) {
    Say 'Кеш оптимізації доставки'
    try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop; Write-Host '  готово' } catch { Write-Host "  пропущено: $($_.Exception.Message)" }
}
if ($WinTemp) {
    Say 'Системна папка Temp (файли, старші за добу)'
    $cut = (Get-Date).AddDays(-1)
    Get-ChildItem "$env:WINDIR\Temp" -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt $cut } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host '  готово'
}
if ($Hiber) {
    Say 'Зменшую файл сплячого режиму (швидкий запуск лишається)'
    powercfg /h /type reduced
    Write-Host '  готово'
}
if ($WinSxS) {
    Say 'Старі компоненти Windows (WinSxS). Це може тривати 5–20 хвилин, не закривай вікно'
    Dism.exe /Online /Cleanup-Image /StartComponentCleanup
}

$freed = [math]::Max([double]0, (Get-PSDrive ($env:SystemDrive.TrimEnd(':'))).Free - $before)
try { $dd = Join-Path $env:LOCALAPPDATA 'Broomly'; if (-not (Test-Path $dd)) { New-Item -ItemType Directory $dd -Force | Out-Null }; Add-Content -Path (Join-Path $dd 'history.log') -Value ("{0}`t{1}`tadmin" -f (Get-Date -Format 'dd.MM.yyyy HH:mm'), $freed) -Encoding UTF8 } catch {}
Write-Host ''
Write-Host ('Готово! Звільнено {0:N2} ГБ. Вільно на системному диску: {1:N1} ГБ' -f ($freed / 1GB), ((Get-PSDrive ($env:SystemDrive.TrimEnd(':'))).Free / 1GB)) -ForegroundColor Green
Write-Host 'Натисни Enter, щоб закрити.'
[void](Read-Host)
