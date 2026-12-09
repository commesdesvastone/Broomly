# Публікує Broomly на GitHub: публічний репозиторій + реліз з інсталятором.
# Потрібно: gh auth login (один раз). Пошта в комітах: прихована адреса GitHub (noreply).
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root
$gh = 'C:\Program Files\GitHub CLI\gh.exe'
$version = '1.0.0'
$setup = Join-Path $root "dist\BroomlySetup-$version.exe"
if (-not (Test-Path $setup)) { & (Join-Path $root 'build.ps1') }

# Як у BannerLab: якщо gh не залогінений, беремо збережений вхід Git Credential Manager
# лише для цього процесу (нікуди не виводиться і не зберігається).
& $gh auth status *> $null
if ($LASTEXITCODE -ne 0) {
    $cred = "protocol=https`nhost=github.com`n`n" | git credential fill
    $pw = ($cred | Where-Object { $_ -like 'password=*' } | Select-Object -First 1)
    if ($pw) { $env:GH_TOKEN = $pw.Substring(9) }
    Remove-Variable cred, pw -ErrorAction SilentlyContinue
}
$login = & $gh api user --jq .login
$id = & $gh api user --jq .id
if (-not $login) { throw 'Не вдалося отримати акаунт GitHub. Виконай gh auth login.' }
"Акаунт: $login"

git config --local user.name $login
git config --local user.email "$id+$login@users.noreply.github.com"
git config --local --replace-all credential.helper ''
git config --local --add credential.helper "!'C:/Program Files/GitHub CLI/gh.exe' auth git-credential"

git add -A
if (-not (git rev-parse --verify HEAD 2>$null)) { git commit -q -m "Broomly $version" }

& $gh repo view "$login/Broomly" *> $null
if ($LASTEXITCODE -ne 0) {
    & $gh repo create Broomly --public --description 'Чищення та огляд ПК для Windows 10/11' --homepage ''
}
if (-not (git remote 2>$null | Select-String -SimpleMatch 'origin')) { git remote add origin "https://github.com/$login/Broomly.git" }
git push -u origin main

$notes = @"
Перший реліз Broomly.

**Що вміє:** огляд ПК з оцінкою й порадами, чищення кешів і тимчасових файлів (лише програм, які є на комп'ютері), великі файли, безпечний пошук дублікатів, автозапуск, розклад автоматичного чищення, глибоке чищення Windows.

**Як встановити:** завантаж ``BroomlySetup-$version.exe`` і запусти. Права адміністратора не потрібні.

Інсталятор не підписаний, тому Windows SmartScreen може попередити: «Докладніше» → «Виконати в будь-якому разі».
"@
& $gh release create "v$version" $setup "$setup.sha256" --title "Broomly $version" --notes $notes
"ГОТОВО: https://github.com/$login/Broomly/releases/tag/v$version"
