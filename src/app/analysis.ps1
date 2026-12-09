# Broomly — аналіз комп'ютера: що за залізо, у якому стані, що можна покращити.
# Потребує core.ps1 і tools.ps1 (Format-Size, Get-FixedDrives, Get-StartupItems).

function Get-PcReport {
    $r = @{ Tips = @() }
    $tip = { param($level, $title, $text, $page, $btn) $r.Tips += @{ Level = $level; Title = $title; Text = $text; Page = $page; Button = $btn } }

    # ── Залізо й система ──
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'Basic|Remote|Virtual|Parsec|Meta' } | ForEach-Object { $_.Name.Trim() })
    $ramMods = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    $isLaptop = [bool](Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue)

    $totalRam = if ($os) { [long]$os.TotalVisibleMemorySize * 1KB } else { 0 }
    $freeRam = if ($os) { [long]$os.FreePhysicalMemory * 1KB } else { 0 }
    $speed = ($ramMods | Measure-Object Speed -Maximum).Maximum
    $uptime = if ($os) { (Get-Date) - $os.LastBootUpTime } else { [TimeSpan]::Zero }

    $r.Windows = if ($os) { '{0} (збірка {1})' -f ($os.Caption -replace '^(Microsoft|Майкрософт)\s+', ''), $os.BuildNumber } else { 'Windows' }
    $r.Cpu = if ($cpu) { ($cpu.Name -replace '\s+', ' ').Trim() } else { '—' }
    $r.CpuCores = if ($cpu) { '{0} ядер · {1} потоків' -f $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors } else { '' }
    $r.Gpu = if ($gpus) { $gpus -join ' + ' } else { '—' }
    $r.Ram = '{0:N0} ГБ' -f [math]::Round($totalRam / 1GB)
    $r.RamDetail = '{0} модул{1}{2} · зайнято {3:N0}%' -f $ramMods.Count, $(if ($ramMods.Count -eq 1) { 'ь' } else { 'і' }), $(if ($speed) { " · $speed МГц" } else { '' }), $(if ($totalRam) { 100 * ($totalRam - $freeRam) / $totalRam } else { 0 })
    $r.Device = if ($isLaptop) { 'Ноутбук' } else { 'Стаціонарний ПК' }
    $r.Uptime = if ($uptime.TotalDays -ge 1) { '{0} дн. {1} год.' -f [int][math]::Floor($uptime.TotalDays), $uptime.Hours } else { '{0} год. {1} хв.' -f $uptime.Hours, $uptime.Minutes }

    # ── Диски ──
    $r.Drives = @(Get-FixedDrives)
    foreach ($d in $r.Drives) {
        $pct = if ($d.Total) { 100.0 * $d.Free / $d.Total } else { 100 }
        $name = if ($d.System) { "Системний диск $($d.Letter)" } else { "Диск $($d.Letter)" }
        if ($d.Health -and $d.Health -ne 'Healthy') {
            & $tip 'bad' "$name — проблеми зі здоров'ям диска" "Windows позначає диск як «$($d.Health)». Зроби резервну копію важливих файлів якнайшвидше." $null $null
        }
        if ($d.System) {
            if ($pct -lt 10) { & $tip 'bad' "$name майже заповнений" ('Вільно лише {0} ({1:N0}%). Windows і програми почнуть гальмувати.' -f (Format-Size $d.Free), $pct) 'PageClean' 'Почистити' }
            elseif ($pct -lt 20) { & $tip 'warn' "$name заповнюється" ('Вільно {0} ({1:N0}%). Краще тримати хоча б 20%.' -f (Format-Size $d.Free), $pct) 'PageLarge' 'Великі файли' }
            if ($d.Type -eq 'HDD') { & $tip 'warn' 'Windows стоїть на жорсткому диску (HDD)' 'Це найчастіша причина повільного запуску. Перехід на SSD прискорить компʼютер у кілька разів.' $null $null }
        } elseif ($pct -lt 5) {
            & $tip 'warn' "$name майже заповнений" ('Вільно {0}.' -f (Format-Size $d.Free)) 'PageDups' 'Дублікати'
        }
    }

    # ── Пам'ять ──
    if ($totalRam -gt 0 -and $totalRam -lt 7.5GB) {
        & $tip 'warn' "Мало оперативної пам'яті ($($r.Ram))" 'Для браузера з вкладками, ігор і відео сьогодні потрібно від 16 ГБ. Закривай непотрібні програми або додай модуль памʼяті.' $null $null
    }
    if ($totalRam -gt 0 -and ($totalRam - $freeRam) / $totalRam -gt 0.85) {
        $top = Get-Process -ErrorAction SilentlyContinue | Group-Object ProcessName | ForEach-Object { [pscustomobject]@{ N = $_.Name; B = ($_.Group | Measure-Object WorkingSet64 -Sum).Sum } } | Sort-Object B -Descending | Select-Object -First 3
        & $tip 'warn' "Пам'ять зараз майже вся зайнята" ('Найбільше їдять: ' + (($top | ForEach-Object { '{0} ({1})' -f $_.N, (Format-Size $_.B) }) -join ', ')) $null $null
    }

    # ── Автозапуск ──
    try {
        $st = @(Get-StartupItems)
        $on = @($st | Where-Object { $_.Enabled -and -not $_.System })
        $r.StartupOn = $on.Count
        if ($on.Count -ge 6) { & $tip 'warn' "Багато програм в автозапуску: $($on.Count)" 'Кожна з них сповільнює вмикання компʼютера і забирає памʼять.' 'PageStartup' 'Автозапуск' }
        elseif ($on.Count -ge 3) { & $tip 'info' "Програм в автозапуску: $($on.Count)" 'Перевір, чи всі вони потрібні одразу після вмикання.' 'PageStartup' 'Автозапуск' }
    } catch { $r.StartupOn = 0 }

    # ── Захист ──
    $avNames = @(); $avOn = $false
    try {
        foreach ($av in (Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop)) {
            $avNames += $av.displayName
            if (([int]$av.productState -band 0x1000) -ne 0) { $avOn = $true }
        }
    } catch {}
    $r.Antivirus = if ($avNames) { ($avNames | Select-Object -Unique) -join ', ' } else { 'не визначено' }
    if ($avNames -and -not $avOn) { & $tip 'bad' 'Антивірус вимкнений' "Захист у реальному часі не працює ($($r.Antivirus)). Увімкни його в «Безпеці Windows»." $null $null }
    try {
        $mp = Get-MpComputerStatus -ErrorAction Stop
        if ($mp.AntivirusEnabled -and $mp.AntivirusSignatureAge -gt 7) { & $tip 'warn' 'Бази антивірусу застаріли' "Останнє оновлення баз — $($mp.AntivirusSignatureAge) дн. тому. Запусти оновлення Windows." $null $null }
    } catch {}

    # ── Оновлення й перезавантаження ──
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') {
        & $tip 'warn' 'Windows чекає на перезавантаження' 'Оновлення завантажені, але не встановляться, доки не перезавантажиш компʼютер.' $null $null
    } elseif ($uptime.TotalDays -ge 7) {
        & $tip 'info' ('Компʼютер не перезавантажувався {0} днів' -f [int]$uptime.TotalDays) 'Перезавантаження звільняє памʼять і допомагає, коли система гальмує. Режим сну — це не перезавантаження.' $null $null
    }

    # ── Живлення ──
    try {
        $scheme = (powercfg /getactivescheme) -join ' '
        if ($scheme -match 'a1841308-3541-4fab-bc81-f71556f20b4a' -and -not $isLaptop) {
            & $tip 'warn' 'Увімкнено режим «Економія енергії»' 'На стаціонарному ПК він лише сповільнює процесор. Обери «Збалансований» у налаштуваннях живлення.' $null $null
        }
    } catch {}

    # ── Сміття, яке видно одразу ──
    $tempCat = $Categories | Where-Object { $_.Name -eq 'Тимчасові файли' } | Select-Object -First 1
    $binCat = $Categories | Where-Object { $_.Kind -eq 'recycle' } | Select-Object -First 1
    $tempB = if ($tempCat) { Measure-Category $tempCat } else { 0 }
    $binB = if ($binCat) { Measure-Category $binCat } else { 0 }
    if ($tempB -gt 1GB) { & $tip 'warn' ('Тимчасові файли займають ' + (Format-Size $tempB)) 'Їх можна безпечно видалити.' 'PageClean' 'Почистити' }
    if ($binB -gt 1GB) { & $tip 'info' ('У кошику ' + (Format-Size $binB)) 'Якщо там нічого не потрібно, спорожни його на вкладці «Чищення».' 'PageClean' 'Почистити' }

    # ── Оцінка ──
    $score = 100
    foreach ($t in $r.Tips) { switch ($t.Level) { 'bad' { $score -= 22 } 'warn' { $score -= 9 } 'info' { $score -= 3 } } }
    $r.Score = [math]::Max(5, $score)
    $r.Verdict = if ($r.Score -ge 85) { 'Компʼютер у доброму стані' } elseif ($r.Score -ge 60) { 'Є що покращити' } else { 'Потребує уваги' }
    $order = @{ bad = 0; warn = 1; info = 2 }
    $r.Tips = @($r.Tips | Sort-Object { $order[$_.Level] })
    if (-not $r.Tips) { $r.Tips = @(@{ Level = 'ok'; Title = 'Усе гаразд'; Text = 'Broomly не знайшов проблем. Час від часу запускай чищення, щоб так і лишалося.'; Page = $null; Button = $null }) }
    return $r
}
