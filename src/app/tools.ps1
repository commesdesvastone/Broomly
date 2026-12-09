# Broomly — додаткові інструменти: великі файли, дублікати, автозапуск, розклад.

$TaskName = 'Broomly-Auto'
$AppDir = Split-Path -Parent $PSCommandPath
$LauncherExe = Join-Path (Split-Path -Parent $AppDir) 'Broomly.exe'
$DataDir = Join-Path $env:LOCALAPPDATA 'Broomly'
if (-not $SysDrive) { $SysDrive = if ($env:SystemDrive) { $env:SystemDrive } else { 'C:' } }

# Шляхи, які не можна видаляти з програми
$ProtectedPatterns = @(
    '\\Temp\\claude\\',
    '\\AppData\\Local\\Programs\\',      # встановлені програми
    '\\AppData\\Local\\Microsoft\\WindowsApps\\',
    '\\AppData\\Local\\Packages\\',      # програми з Microsoft Store
    '\\OneDrive[^\\]*\\'                 # файли в хмарі: видалення прибере їх і з інших пристроїв
)
# Файли програм та ігор: якщо видалити, програма чи гра зламається
$ProgramExt = '^\.(exe|dll|sys|vpk|pak|bin|dat|so|ocx|msi|cab|bundle|assets|resource|ucas|utoc|rpf|wad|bsa|forge|big|arc)$'
$ProgramDirPattern = '\\(steamapps|SteamLibrary|Epic Games|Rockstar|Rockstar Games|Riot Games|Ubisoft|EA Games|Battle\.net|GOG Games|XboxGames|WindowsApps|Program Files|Program Files \(x86\)|Adobe[^\\]*|Photoshop[^\\]*|site-packages|node_modules|\.venv)\\'

# Повертає причину захисту або $null
function Get-ProtectReason([string]$p) {
    if ($p -match '\\\.cache\\(huggingface|torch|whisper|lm-studio)\\|\\\.ollama\\') { return 'моделі штучного інтелекту' }
    if ($p -match '\\OneDrive[^\\]*\\') { return 'файл у OneDrive' }
    foreach ($x in $ProtectedPatterns) { if ($p -match $x) { return 'потрібно встановленій програмі' } }
    if ($p -match $ProgramDirPattern) { return 'файли гри чи програми' }
    if ([IO.Path]::GetExtension($p).ToLower() -match $ProgramExt) { return 'файл програми' }
    return $null
}
function Test-Protected([string]$p) { return [bool](Get-ProtectReason $p) }
function Test-AppData([string]$p) { return $p -match '\\AppData\\' }

$SkipDirs = @('Windows', 'Program Files', 'Program Files (x86)', 'ProgramData', '$Recycle.Bin', 'System Volume Information',
              'Recovery', '$WinREAgent', '$SysReset', '$Windows.~BT', '$Windows.~WS', 'Config.Msi', 'PerfLogs')

# Обхід папок без заходу в посилання (junction); викликає $onFile для кожного файлу від MinBytes
function Invoke-Walk([string]$root, [long]$minBytes, [scriptblock]$onFile, $Queue, [string[]]$skipNames = @()) {
    $rp = [System.IO.FileAttributes]::ReparsePoint
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($root)
    $n = 0
    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        $items = $null
        try { $items = ([System.IO.DirectoryInfo]::new($dir)).GetFileSystemInfos() } catch { continue }
        foreach ($i in $items) {
            if ($i -is [System.IO.FileInfo]) {
                if ($i.Length -ge $minBytes) { & $onFile $i }
            } elseif (($i.Attributes -band $rp) -eq 0) {
                if ($skipNames -contains $i.Name) { continue }
                $stack.Push($i.FullName)
            }
        }
        $n++
        if ($Queue -and ($n % 400 -eq 0)) { $Queue.Enqueue(@{ Type = 'progress'; Text = $dir }) }
    }
}

function Get-RootDirs([string]$drive, [bool]$skipSystem) {
    $root = "$drive\"
    $dirs = @()
    try { $dirs = ([System.IO.DirectoryInfo]::new($root)).GetDirectories() } catch {}
    foreach ($d in $dirs) {
        if (($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { continue }
        if ($skipSystem -and ($SkipDirs -contains $d.Name)) { continue }
        if ($d.Name -in @('$Recycle.Bin', 'System Volume Information')) { continue }
        $d.FullName
    }
}

# ─── Диски ───────────────────────────────────────────────────────────────────
# Усі локальні диски з типом (SSD/HDD), розміром і станом
function Get-FixedDrives {
    $media = @{}
    try {
        foreach ($p in (Get-Partition -ErrorAction Stop | Where-Object DriveLetter)) {
            $pd = Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { $_.DeviceId -eq [string]$p.DiskNumber } | Select-Object -First 1
            if ($pd) { $media[[string]$p.DriveLetter] = @{ Media = [string]$pd.MediaType; Health = [string]$pd.HealthStatus; Model = $pd.FriendlyName; Bus = [string]$pd.BusType } }
        }
    } catch {}
    foreach ($d in [System.IO.DriveInfo]::GetDrives()) {
        if ($d.DriveType -ne 'Fixed' -or -not $d.IsReady) { continue }
        $letter = $d.Name.Substring(0, 1)
        $m = $media[$letter]
        $type = if ($m -and $m.Media -eq 'HDD') { 'HDD' } elseif ($m -and $m.Media -eq 'SSD') { if ($m.Bus -eq 'NVMe') { 'NVMe SSD' } else { 'SSD' } } else { 'Диск' }
        @{ Letter = "${letter}:"; Label = $d.VolumeLabel; Total = [long]$d.TotalSize; Free = [long]$d.AvailableFreeSpace
           Type = $type; Health = $(if ($m) { $m.Health } else { '' }); Model = $(if ($m) { $m.Model } else { '' })
           System = ("${letter}:" -eq $SysDrive) }
    }
}

# ─── Великі файли на системному диску ────────────────────────────────────────
function Find-LargeFiles($Queue, [long]$MinBytes = 200MB, [int]$Top = 40) {
    $found = New-Object System.Collections.Generic.List[object]
    $cb = { param($f) $found.Add($f) }
    foreach ($d in (Get-RootDirs $SysDrive $true)) { Invoke-Walk $d $MinBytes $cb $Queue }
    # файли прямо в корені диска, крім системних
    try {
        ([System.IO.DirectoryInfo]::new("$SysDrive\")).GetFiles() | Where-Object { $_.Length -ge $MinBytes -and $_.Extension -ne '.sys' } | ForEach-Object { $found.Add($_) }
    } catch {}
    $list = $found | Sort-Object Length -Descending | Select-Object -First $Top | ForEach-Object {
        @{ Path = $_.FullName; Name = $_.Name; Folder = $_.DirectoryName; Bytes = [long]$_.Length; Date = $_.LastWriteTime.ToString('dd.MM.yyyy')
           Protected = (Test-Protected $_.FullName); Reason = (Get-ProtectReason $_.FullName); AppData = (Test-AppData $_.FullName) }
    }
    $Queue.Enqueue(@{ Type = 'large'; Items = @($list) })
}

# ─── Дублікати ───────────────────────────────────────────────────────────────
function Get-SampleHash([string]$path) {
    # MD5 з трьох шматків по 1 МБ (початок, середина, кінець) + розмір: швидка попередня перевірка
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $fs = [System.IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
    try {
        $len = $fs.Length
        $chunk = 1MB
        $buf = New-Object byte[] $chunk
        $ms = New-Object System.IO.MemoryStream
        foreach ($pos in @(0, [long][math]::Max([double]0, ($len / 2) - $chunk / 2), [long][math]::Max([double]0, $len - $chunk))) {
            [void]$fs.Seek($pos, 'Begin')
            $r = $fs.Read($buf, 0, $chunk)
            $ms.Write($buf, 0, $r)
        }
        $h = $md5.ComputeHash($ms.ToArray())
        return ([BitConverter]::ToString($h) + '-' + $len)
    } finally { $fs.Dispose(); $md5.Dispose() }
}

function Get-FullHash([string]$path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $fs = [System.IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
    try { return [BitConverter]::ToString($sha.ComputeHash($fs)) } finally { $fs.Dispose(); $sha.Dispose() }
}

function Find-Duplicates($Queue, [string[]]$Drives, [long]$MinBytes = 50MB) {
    $bySize = @{}
    $cb = { param($f) $k = $f.Length; if (-not $bySize.ContainsKey($k)) { $bySize[$k] = New-Object System.Collections.Generic.List[string] }; $bySize[$k].Add($f.FullName) }
    foreach ($drv in $Drives) {
        foreach ($d in (Get-RootDirs $drv $true)) { Invoke-Walk $d $MinBytes $cb $Queue @('AppData') }
    }
    $groups = @()
    $cands = @($bySize.GetEnumerator() | Where-Object { $_.Value.Count -ge 2 })
    $k = 0
    foreach ($e in $cands) {
        $k++
        $Queue.Enqueue(@{ Type = 'progress'; Text = "Порівнюю вміст: $k з $($cands.Count)" })
        $byHash = @{}
        foreach ($p in $e.Value) {
            try { $h = Get-SampleHash $p } catch { continue }
            if (-not $byHash.ContainsKey($h)) { $byHash[$h] = @() }
            $byHash[$h] += $p
        }
        foreach ($g in $byHash.Values) {
            if ($g.Count -ge 2) {
                $files = @($g | ForEach-Object { @{ Path = $_; Protected = (Test-Protected $_); Reason = (Get-ProtectReason $_); Date = (Get-Item -LiteralPath $_).LastWriteTime.ToString('dd.MM.yyyy') } })
                # групи, де нічого не можна видалити (файли ігор, програм, хмари), не показуємо
                if (@($files | Where-Object { -not $_.Protected }).Count -gt 0) { $groups += @{ Bytes = [long]$e.Key; Files = $files } }
            }
        }
    }
    $groups = @($groups | Sort-Object { $_.Bytes * ($_.Files.Count - 1) } -Descending)
    $Queue.Enqueue(@{ Type = 'dups'; Groups = $groups })
}

# Видаляє копію лише після повної перевірки, що інша копія ідентична
function Remove-VerifiedDuplicate($Queue, [string]$Target, [string[]]$Others) {
    $Queue.Enqueue(@{ Type = 'progress'; Text = 'Повністю перевіряю вміст перед видаленням…' })
    $keep = $Others | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $keep) { $Queue.Enqueue(@{ Type = 'dupdeleted'; Path = $Target; Ok = $false; Text = 'Інша копія не знайдена — не видаляю' }); return }
    try {
        if ((Get-Item -LiteralPath $Target).Length -ne (Get-Item -LiteralPath $keep).Length -or (Get-FullHash $Target) -ne (Get-FullHash $keep)) {
            $Queue.Enqueue(@{ Type = 'dupdeleted'; Path = $Target; Ok = $false; Text = 'Файли відрізняються — не видаляю' }); return
        }
        [System.IO.File]::Delete($Target)
        $Queue.Enqueue(@{ Type = 'dupdeleted'; Path = $Target; Ok = $true; Text = "Видалено. Копія лишилась: $keep" })
    } catch {
        $Queue.Enqueue(@{ Type = 'dupdeleted'; Path = $Target; Ok = $false; Text = 'Не вдалося: ' + $_.Exception.Message })
    }
}

# ─── Автозапуск ──────────────────────────────────────────────────────────────
$ApprovedBase = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'

function Get-ExePath([string]$cmd) {
    if (-not $cmd) { return $null }
    $cmd = [Environment]::ExpandEnvironmentVariables($cmd.Trim())
    if ($cmd -match '^"([^"]+)"') { return $Matches[1] }
    if ($cmd -match '^(.+?\.exe)\b') { return $Matches[1] }
    return ($cmd -split ' ')[0]
}

function Get-StartupItems {
    $sources = @(
        @{ Hive = 'HKCU'; Run = 'Software\Microsoft\Windows\CurrentVersion\Run'; Approved = 'Run'; Editable = $true }
        @{ Hive = 'HKLM'; Run = 'Software\Microsoft\Windows\CurrentVersion\Run'; Approved = 'Run'; Editable = $false }
        @{ Hive = 'HKLM'; Run = 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Approved = 'Run32'; Editable = $false }
    )
    $out = @()
    foreach ($s in $sources) {
        $key = "$($s.Hive):\$($s.Run)"
        $p = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
        if (-not $p) { continue }
        $ap = Get-ItemProperty -LiteralPath "$($s.Hive):\$ApprovedBase\$($s.Approved)" -ErrorAction SilentlyContinue
        foreach ($prop in $p.PSObject.Properties) {
            if ($prop.Name -like 'PS*') { continue }
            $v = $null; if ($ap) { $v = $ap.($prop.Name) }
            $out += @{ Name = $prop.Name; Command = [string]$prop.Value; Exe = (Get-ExePath ([string]$prop.Value))
                       Hive = $s.Hive; Approved = $s.Approved; Editable = $s.Editable
                       Enabled = (-not ($v -is [byte[]]) -or (($v[0] -band 1) -eq 0)) }
        }
    }
    $folders = @(
        @{ Path = [Environment]::GetFolderPath('Startup'); Hive = 'HKCU'; Editable = $true }
        @{ Path = [Environment]::GetFolderPath('CommonStartup'); Hive = 'HKLM'; Editable = $false }
    )
    $sh = New-Object -ComObject WScript.Shell
    foreach ($f in $folders) {
        if (-not (Test-Path -LiteralPath $f.Path)) { continue }
        $ap = Get-ItemProperty -LiteralPath "$($f.Hive):\$ApprovedBase\StartupFolder" -ErrorAction SilentlyContinue
        Get-ChildItem -LiteralPath $f.Path -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' } | ForEach-Object {
            $target = $_.FullName
            if ($_.Extension -eq '.lnk') { try { $target = $sh.CreateShortcut($_.FullName).TargetPath } catch {} }
            $v = $null; if ($ap) { $v = $ap.($_.Name) }
            $out += @{ Name = $_.BaseName; ValueName = $_.Name; Command = $target; Exe = $target
                       Hive = $f.Hive; Approved = 'StartupFolder'; Editable = $f.Editable
                       Enabled = (-not ($v -is [byte[]]) -or (($v[0] -band 1) -eq 0)) }
        }
    }
    foreach ($o in $out) {
        $o.Display = $o.Name
        if ($o.Name -like 'MicrosoftEdgeAutoLaunch*') { $o.Display = 'Microsoft Edge' }
        $o.Publisher = ''
        if ($o.Exe -and (Test-Path -LiteralPath $o.Exe)) {
            $vi = (Get-Item -LiteralPath $o.Exe).VersionInfo
            if ($vi.FileDescription) { $o.Publisher = $vi.FileDescription }
            if ($vi.CompanyName) { $o.Publisher = ($o.Publisher + ' · ' + $vi.CompanyName).Trim(' ·') }
        }
        $o.System = ($o.Name -in @('SecurityHealth', 'WindowsDefender', 'RtkAudUService', 'RTHDVCPL', 'IgfxTray', 'HotKeysCmds', 'Persistence', 'SynTPEnh', 'ETDCtrl')) -or ($o.Publisher -match 'Realtek|Synaptics|ELAN|Intel\(R\) Graphics|Windows Security')
    }
    return $out
}

function Set-StartupItem($item, [bool]$enabled) {
    $key = "$($item.Hive):\$ApprovedBase\$($item.Approved)"
    if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
    $name = if ($item.ValueName) { $item.ValueName } else { $item.Name }
    $val = if ($enabled) { [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) } else { [byte[]](3, 0, 0, 0) + [BitConverter]::GetBytes([DateTime]::Now.ToFileTime()) }
    Set-ItemProperty -LiteralPath $key -Name $name -Value $val -Type Binary
}

# ─── Розклад ─────────────────────────────────────────────────────────────────
function Get-AutoSchedule {
    $t = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if (-not $t) { return @{ On = $false } }
    $tr = $t.Triggers | Select-Object -First 1
    $at = if ($tr.StartBoundary) { ([datetime]$tr.StartBoundary).ToString('HH:mm') } else { '12:00' }
    $weekly = $tr.CimClass.CimClassName -eq 'MSFT_TaskWeeklyTrigger'
    $day = 0
    if ($weekly -and $tr.DaysOfWeek) { for ($i = 0; $i -lt 7; $i++) { if ($tr.DaysOfWeek -band (1 -shl $i)) { $day = $i; break } } }
    return @{ On = ($t.State -ne 'Disabled'); Weekly = $weekly; Day = $day; Time = $at }
}

function Set-AutoSchedule([bool]$on, [bool]$weekly, [int]$day, [string]$time) {
    if (-not $on) { Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue; return }
    $action = if (Test-Path -LiteralPath $LauncherExe) { New-ScheduledTaskAction -Execute $LauncherExe -Argument '--auto' }
              else { New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "{0}"' -f (Join-Path $AppDir 'auto.ps1')) }
    $at = [datetime]::ParseExact($time, 'HH:mm', $null)
    $trigger = if ($weekly) { New-ScheduledTaskTrigger -Weekly -DaysOfWeek ([System.DayOfWeek]$day) -At $at } else { New-ScheduledTaskTrigger -Daily -At $at }
    $settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 1)
    $principal = New-ScheduledTaskPrincipal -UserId ([Security.Principal.WindowsIdentity]::GetCurrent().Name) -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description 'Broomly: автоматичне чищення кешів' -Force | Out-Null
}

function Get-LastAutoRun {
    $h = Join-Path $DataDir 'history.log'
    if (-not (Test-Path $h)) { return $null }
    $last = Get-Content $h -Encoding UTF8 -Tail 1
    if (-not $last) { return $null }
    $parts = $last -split "`t"
    return @{ When = $parts[0]; Freed = [long]$parts[1]; Source = $parts[2] }
}

function Add-History([long]$freed, [string]$source) {
    if (-not (Test-Path $DataDir)) { New-Item -ItemType Directory -Path $DataDir -Force | Out-Null }
    $h = Join-Path $DataDir 'history.log'
    Add-Content -Path $h -Value ("{0}`t{1}`t{2}" -f (Get-Date -Format 'dd.MM.yyyy HH:mm'), $freed, $source) -Encoding UTF8
}
