# Публікує Broomly на GitHub: публічний репозиторій + реліз з інсталятором.
# Потрібно: gh auth login (один раз). Пошта в комітах: прихована адреса GitHub (noreply).
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root
$gh = 'C:\Program Files\GitHub CLI\gh.exe'
$version = '1.0.1'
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
git config --local --unset-all credential.helper
git config --local --add credential.helper "!'C:/Program Files/GitHub CLI/gh.exe' auth git-credential"

git add -A
if (git status --porcelain) { git commit -q -m "Broomly $version" }

& $gh repo view "$login/Broomly" *> $null
if ($LASTEXITCODE -ne 0) {
    & $gh repo create Broomly --public --description 'Чищення та огляд ПК для Windows 10/11'
    if ($LASTEXITCODE -ne 0) { throw 'Не вдалося створити репозиторій' }
}
if (-not (git remote 2>$null | Select-String -SimpleMatch 'origin')) { git remote add origin "https://github.com/$login/Broomly.git" }
git push -u origin main
if ($LASTEXITCODE -ne 0) { throw 'Не вдалося завантажити код' }

$notes = @"
**Виправлено:** помилка «Cannot convert argument "val2" … to type System.Int32» під час перевірки чи чищення, коли кеш або звільнене місце були більші за 2 ГБ.

**Як встановити:** завантаж ``BroomlySetup-$version.exe`` і запусти. Права адміністратора не потрібні. Якщо Broomly вже встановлений, нова версія просто встановиться поверх старої.

Інсталятор не підписаний цифровим сертифікатом:
- якщо з'явилось **SmartScreen** («Windows захистив ваш комп'ютер»), натисни «Докладніше» → «Виконати в будь-якому разі»;
- якщо з'явилось **«Інтелектуальне керування програмами заблокувало…»**, то непідписані програми на цьому ПК не запускаються взагалі. Їх можна дозволити лише вимкнувши цей захист: «Безпека Windows» → «Керування програмами й браузером» → «Параметри інтелектуального керування програмами» → «Вимкнуто». У багатьох версіях Windows увімкнути його назад можна лише перевстановленням Windows.
"@
& $gh release create "v$version" $setup "$setup.sha256" --title "Broomly $version" --notes $notes
"ГОТОВО: https://github.com/$login/Broomly/releases/tag/v$version"
