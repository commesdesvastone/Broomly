# Broomly — що чистити і як. Вікно (broomly.ps1) лише показує це.
# Категорії підлаштовуються під комп'ютер: показуються лише ті, чиї папки існують.

$L = $env:LOCALAPPDATA
$R = $env:APPDATA
$U = $env:USERPROFILE
$SysDrive = if ($env:SystemDrive) { $env:SystemDrive } else { 'C:' }

# Кеші браузерів на рушії Chromium: профілі Default, Profile 1, ...
function Get-ChromiumCacheDirs([string]$userData) {
    $out = @()
    if (Test-Path -LiteralPath $userData) {
        $profiles = @(Get-ChildItem -LiteralPath $userData -Directory -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(Default|Profile \d+|Guest Profile)$' })
        # Opera тримає кеш прямо в папці користувача
        if (-not $profiles) { $profiles = @(Get-Item -LiteralPath $userData -Force) }
        foreach ($p in $profiles) { foreach ($c in 'Cache', 'Code Cache', 'GPUCache') { $out += (Join-Path $p.FullName $c) } }
    }
    return $out
}

function Get-FirefoxCacheDirs {
    $base = "$L\Mozilla\Firefox\Profiles"
    if (-not (Test-Path -LiteralPath $base)) { return @() }
    return @(Get-ChildItem -LiteralPath $base -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName 'cache2' })
}

# Kind: contents = вміст папок; files = окремі файли за маскою; recycle = кошик
# Glyph: символ зі шрифту Segoe Fluent Icons
$Categories = @(
    @{ Name = 'Тимчасові файли';   Desc = 'Temp, старші за добу'; Glyph = [char]0xE7B8; Kind = 'contents'; Paths = { @($env:TEMP) }; Exclude = @('claude'); MinAgeHours = 24; Proc = ''; Default = $true; Always = $true }
    @{ Name = 'Кеш Chrome';        Desc = 'Збережені копії сторінок'; Glyph = [char]0xE774; Kind = 'contents'; Paths = { Get-ChromiumCacheDirs "$L\Google\Chrome\User Data" }; Proc = '^chrome$'; App = 'Chrome'; Default = $true }
    @{ Name = 'Кеш Edge';          Desc = 'Збережені копії сторінок'; Glyph = [char]0xE774; Kind = 'contents'; Paths = { Get-ChromiumCacheDirs "$L\Microsoft\Edge\User Data" }; Proc = '^msedge$'; App = 'Edge'; Default = $true }
    @{ Name = 'Кеш Firefox';       Desc = 'Збережені копії сторінок'; Glyph = [char]0xE774; Kind = 'contents'; Paths = { Get-FirefoxCacheDirs }; Proc = '^firefox$'; App = 'Firefox'; Default = $true }
    @{ Name = 'Кеш Opera';         Desc = 'Збережені копії сторінок'; Glyph = [char]0xE774; Kind = 'contents'; Paths = { @(Get-ChromiumCacheDirs "$L\Opera Software\Opera Stable") + @(Get-ChromiumCacheDirs "$L\Opera Software\Opera GX Stable") }; Proc = '^opera$'; App = 'Opera'; Default = $true }
    @{ Name = 'Кеш Brave';         Desc = 'Збережені копії сторінок'; Glyph = [char]0xE774; Kind = 'contents'; Paths = { Get-ChromiumCacheDirs "$L\BraveSoftware\Brave-Browser\User Data" }; Proc = '^brave$'; App = 'Brave'; Default = $true }
    @{ Name = 'Кеш Discord';       Desc = 'Картинки й медіа з чатів'; Glyph = [char]0xE8BD; Kind = 'contents'; Paths = { @("$R\discord\Cache", "$R\discord\Code Cache", "$R\discord\GPUCache") }; Proc = '^Discord$'; App = 'Discord'; Default = $true }
    @{ Name = 'Кеш Telegram';      Desc = 'Медіа з каналів, повідомлення лишаються'; Glyph = [char]0xE8BD; Kind = 'contents'; Paths = { @("$R\Telegram Desktop\tdata\user_data\cache", "$R\Telegram Desktop\tdata\user_data\media_cache") }; Proc = '^Telegram$'; App = 'Telegram'; Default = $false }
    @{ Name = 'Кеш Spotify';       Desc = 'Збережені шматки треків'; Glyph = [char]0xE8D6; Kind = 'contents'; Paths = { @("$L\Spotify\Storage", "$L\Spotify\Data") }; Proc = '^Spotify$'; App = 'Spotify'; Default = $true }
    @{ Name = 'Кеш Steam';         Desc = 'Вбудований браузер магазину'; Glyph = [char]0xE7FC; Kind = 'contents'; Paths = { @("$L\Steam\htmlcache") }; Proc = '^(steam|steamwebhelper)$'; App = 'Steam'; Default = $true }
    @{ Name = 'Кеш Epic Games';    Desc = 'Вбудований браузер лаунчера'; Glyph = [char]0xE7FC; Kind = 'contents'; Paths = { @(Get-ChildItem -Path "$L\EpicGamesLauncher\Saved" -Directory -Filter 'webcache*' -ErrorAction SilentlyContinue | ForEach-Object FullName) }; Proc = '^EpicGamesLauncher$'; App = 'Epic Games'; Default = $true }
    @{ Name = 'Кеш CapCut';        Desc = 'Проєкти не чіпаються'; Glyph = [char]0xE714; Kind = 'contents'; Paths = { @("$L\CapCut\User Data\Cache") }; Proc = 'CapCut'; App = 'CapCut'; Default = $true }
    @{ Name = 'Кеш шейдерів';      Desc = 'NVIDIA, AMD, DirectX · ігри перші хвилини можуть трохи підвисати'; Glyph = [char]0xE7FC; Kind = 'contents'; Paths = { @("$L\NVIDIA\DXCache", "$L\NVIDIA\GLCache", "$L\D3DSCache", "$L\AMD\DxCache", "$L\AMD\DxcCache", "$L\AMD\VkCache") }; Proc = ''; Default = $false }
    @{ Name = 'Кеш pip і npm';     Desc = 'Скачані пакети для програмування'; Glyph = [char]0xE943; Kind = 'contents'; Paths = { @("$L\pip\cache", "$L\npm-cache", "$R\npm-cache") }; Proc = ''; Default = $true }
    @{ Name = 'Скачані драйвери';  Desc = 'Інсталятори NVIDIA та AMD, встановлений драйвер лишається'; Glyph = [char]0xE950; Kind = 'contents'; Paths = { @("$env:ProgramData\NVIDIA Corporation\NVIDIA App\UpdateFramework\ota-artifacts\grd", "$env:ProgramData\NVIDIA Corporation\Downloader", "$SysDrive\AMD") }; Proc = ''; Default = $true }
    @{ Name = 'Звіти про збої';    Desc = 'Аварійні дампи й звіти Windows про помилки'; Glyph = [char]0xE7BA; Kind = 'contents'; Paths = { @("$L\CrashDumps", "$L\Microsoft\Windows\WER\ReportArchive", "$L\Microsoft\Windows\WER\ReportQueue") }; Proc = ''; Default = $true }
    @{ Name = 'Інсталятори з Telegram'; Desc = '.exe і .msi у Downloads\Telegram Desktop'; Glyph = [char]0xE896; Kind = 'files'; Paths = { @("$U\Downloads\Telegram Desktop") }; Masks = @('*.exe', '*.msi'); Proc = ''; Default = $false }
    @{ Name = 'Кошик';             Desc = 'Видаляє назавжди'; Glyph = [char]0xE74D; Kind = 'recycle'; Paths = { @() }; Proc = ''; Default = $false; Always = $true }
)

# Чи є на цьому комп'ютері хоч одна папка категорії
function Test-CategoryPresent($cat) {
    if ($cat.Always) { return $true }
    foreach ($p in (& $cat.Paths)) { if ($p -and (Test-Path -LiteralPath $p)) { return $true } }
    return $false
}

function Get-CategoryItems($cat) {
    $items = New-Object System.Collections.Generic.List[System.IO.FileSystemInfo]
    if ($cat.Kind -eq 'recycle') { return , $items }
    $cutoff = if ($cat.MinAgeHours) { (Get-Date).AddHours(-$cat.MinAgeHours) } else { $null }
    foreach ($p in (& $cat.Paths)) {
        if (-not $p -or -not (Test-Path -LiteralPath $p)) { continue }
        if ($cat.Kind -eq 'files') {
            Get-ChildItem -LiteralPath $p -Recurse -File -Force -ErrorAction SilentlyContinue |
                Where-Object { $n = $_.Name; ($cat.Masks | Where-Object { $n -like $_ }).Count -gt 0 } |
                ForEach-Object { $items.Add($_) }
        } else {
            Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
                if ($cat.Exclude -and ($cat.Exclude -contains $_.Name)) { return }
                if ($cutoff -and $_.LastWriteTime -gt $cutoff) { return }
                $items.Add($_)
            }
        }
    }
    return , $items
}

function Get-RecycleBinDirs {
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -ne $null } | ForEach-Object {
        $d = Join-Path $_.Root ('$Recycle.Bin\' + $sid)
        if (Test-Path -LiteralPath $d) { $d }
    }
}

function Measure-Bytes($items) {
    [long]$s = 0
    foreach ($i in $items) {
        if ($i -is [System.IO.FileInfo]) { $s += $i.Length }
        else {
            $m = (Get-ChildItem -LiteralPath $i.FullName -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
            if ($m) { $s += [long]$m }
        }
    }
    return $s
}

function Measure-Category($cat) {
    if ($cat.Kind -eq 'recycle') {
        $dirs = @(Get-RecycleBinDirs | ForEach-Object { Get-Item -LiteralPath $_ -Force })
        return Measure-Bytes $dirs
    }
    return Measure-Bytes (Get-CategoryItems $cat)
}

function Format-Size([long]$b) {
    if ($b -ge 1GB) { return '{0:N1} ГБ' -f ($b / 1GB) }
    if ($b -ge 1MB) { return '{0:N0} МБ' -f ($b / 1MB) }
    if ($b -gt 0) { return '< 1 МБ' }
    return 'чисто'
}

function Get-RunningApp($cat) {
    if (-not $cat.Proc) { return $null }
    $p = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match $cat.Proc } | Select-Object -First 1
    if ($p) { if ($cat.App) { return $cat.App } else { return $p.ProcessName } }
    return $null
}

function Remove-ItemSafe([System.IO.FileSystemInfo]$i) {
    # .NET видаляє посилання (junction) як посилання і не заходить у папку, на яку воно вказує.
    try {
        if ($i -is [System.IO.FileInfo]) {
            if ($i.IsReadOnly) { $i.IsReadOnly = $false }
            [System.IO.File]::Delete($i.FullName)
        } else {
            [System.IO.Directory]::Delete($i.FullName, $true)
        }
        return $true
    } catch { return $false }
}

function Get-SysFree { return (Get-PSDrive $SysDrive.TrimEnd(':')).Free }

# Фонова робота: пише повідомлення в чергу, вікно їх читає.
function Invoke-Worker([string]$Mode, [int[]]$Indices, $Queue) {
    if ($Mode -eq 'scan') {
        foreach ($i in $Indices) {
            $Queue.Enqueue(@{ Type = 'busy'; Index = $i; Text = 'рахую…' })
            $Queue.Enqueue(@{ Type = 'size'; Index = $i; Bytes = (Measure-Category $Categories[$i]) })
        }
        $Queue.Enqueue(@{ Type = 'done'; Mode = 'scan' })
        return
    }
    $before = Get-SysFree
    foreach ($i in $Indices) {
        $cat = $Categories[$i]
        $app = Get-RunningApp $cat
        if ($app) { $Queue.Enqueue(@{ Type = 'skipped'; Index = $i; Text = "Закрий $app і натисни ще раз" }); continue }
        $Queue.Enqueue(@{ Type = 'busy'; Index = $i; Text = 'чищу…' })
        $was = Measure-Category $cat
        $locked = 0
        if ($cat.Kind -eq 'recycle') {
            if ($was -gt 0) { Clear-RecycleBin -Force -ErrorAction SilentlyContinue }
        } else {
            foreach ($it in (Get-CategoryItems $cat)) { if (-not (Remove-ItemSafe $it)) { $locked++ } }
        }
        $now = Measure-Category $cat
        $Queue.Enqueue(@{ Type = 'cleaned'; Index = $i; Bytes = $now; Freed = [math]::Max([double]0, $was - $now); Locked = $locked })
    }
    $Queue.Enqueue(@{ Type = 'done'; Mode = 'clean'; Freed = [math]::Max([double]0, (Get-SysFree) - $before) })
}
