# Збирає dist\BroomlySetup-<версія>.exe. Потрібен лише Windows 10/11 (компілятор C# з .NET Framework 4).
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$version = '1.0.1'
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }

$build = Join-Path $root 'build'
$stage = Join-Path $build 'stage'
$dist = Join-Path $root 'dist'
if (Test-Path $build) { Remove-Item $build -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage, (Join-Path $stage 'app'), $dist | Out-Null

$icon = Join-Path $root 'src\app\icon.ico'

# 1. Запускач Broomly.exe
& $csc /nologo /codepage:65001 /target:winexe /optimize+ /platform:anycpu "/win32icon:$icon" /reference:System.Windows.Forms.dll `
    "/out:$(Join-Path $stage 'Broomly.exe')" (Join-Path $root 'src\launcher\Launcher.cs')
if ($LASTEXITCODE) { throw 'Не вдалося зібрати Broomly.exe' }

# 2. Файли програми
Copy-Item (Join-Path $root 'src\app\*') (Join-Path $stage 'app') -Recurse

# 3. Архів для інсталятора
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = Join-Path $build 'payload.zip'
[System.IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip, 'Optimal', $false)

# 4. Інсталятор з архівом усередині
$out = Join-Path $dist "BroomlySetup-$version.exe"
& $csc /nologo /codepage:65001 /target:winexe /optimize+ /platform:anycpu "/win32icon:$icon" `
    /reference:System.Windows.Forms.dll /reference:System.Drawing.dll /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll `
    "/resource:$zip,payload.zip" "/out:$out" (Join-Path $root 'src\setup\Setup.cs')
if ($LASTEXITCODE) { throw 'Не вдалося зібрати інсталятор' }

$hash = (Get-FileHash $out -Algorithm SHA256).Hash
"Готово: $out"
'Розмір: {0:N0} КБ' -f ((Get-Item $out).Length / 1KB)
"SHA256: $hash"
Set-Content -Path "$out.sha256" -Value "$hash  $(Split-Path $out -Leaf)" -Encoding ASCII
