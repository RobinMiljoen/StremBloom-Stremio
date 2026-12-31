# Builds StremBloom for Windows: build\StremBloom-Setup.exe. First windows/get-stremio.sh, in Git Bash.
# Needs Rust (MSVC) and Inno Setup 6.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
Push-Location "$root\build\windows"
try {
    cargo build --release --locked --target x86_64-pc-windows-msvc
    if ($LASTEXITCODE) { throw 'cargo build failed' }
} finally { Pop-Location }
$version = (Get-Content "$root\VERSION").Trim()
$commit = (Get-Content "$root\windows\stremio-version.txt")[1].Trim()
$server = (Get-FileHash "$root\build\windows\server.js" -Algorithm SHA256).Hash.ToLower()
& "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe" /Qp "/DAppVersion=$version" "/DStremioCommit=$commit" "/DServerHash=$server" "$PSScriptRoot\installer.iss"
if ($LASTEXITCODE) { throw 'Inno Setup failed' }
Get-Item "$root\build\StremBloom-Setup.exe" | Select-Object Name, Length
