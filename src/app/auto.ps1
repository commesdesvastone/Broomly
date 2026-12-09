# Broomly: тихе автоматичне чищення за розкладом.
# Чистить лише категорії, увімкнені за замовчуванням; кошик та інсталятори не чіпає.
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $Here 'core.ps1')
. (Join-Path $Here 'tools.ps1')

$before = Get-SysFree
$skipped = @()
for ($i = 0; $i -lt $Categories.Count; $i++) {
    $cat = $Categories[$i]
    if (-not (Test-CategoryPresent $cat) -or -not $cat.Default -or $cat.Kind -eq 'recycle' -or $cat.Kind -eq 'files') { continue }
    $app = Get-RunningApp $cat
    if ($app) { $skipped += $app; continue }
    foreach ($it in (Get-CategoryItems $cat)) { [void](Remove-ItemSafe $it) }
}
$freed = [math]::Max([double]0, (Get-SysFree) - $before)
Add-History $freed 'auto'

try {
    [void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
    $tpl = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
    $texts = $tpl.GetElementsByTagName('text')
    [void]$texts.Item(0).AppendChild($tpl.CreateTextNode('Broomly: звільнено ' + (Format-Size $freed)))
    $line2 = ('Вільно на {0} {1:N1} ГБ' -f $SysDrive, ((Get-SysFree) / 1GB))
    if ($skipped) { $line2 += ' · пропущено (відкриті): ' + (($skipped | Select-Object -Unique) -join ', ') }
    [void]$texts.Item(1).AppendChild($tpl.CreateTextNode($line2))
    $toast = [Windows.UI.Notifications.ToastNotification]::new($tpl)
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe').Show($toast)
} catch {}
