# PUBLISH a staged Fare Guard release (run AFTER offer-reader-app\android\release.ps1).
#   powershell -ExecutionPolicy Bypass -File C:\Users\tyhea\fareguard-app\publish.ps1
# 1. creates GitHub release v<ver> on Fare-Guard/fare-guard.github.io with the app attached
#    as FareGuard.apk (so the page's ".../releases/latest/download/FareGuard.apk"
#    link always gets the newest) plus its SHA-256 file
# 2. commits and pushes the page files (index, privacy, version.json)
# This makes the release PUBLIC. APK files themselves are never committed.
param([string]$Repo = 'Fare-Guard/fare-guard.github.io')
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$gh = 'C:\Program Files\GitHub CLI\gh.exe'

$v = Get-Content 'version.json' -Raw | ConvertFrom-Json
$ver = $v.versionName
$apk = Join-Path 'releases' $v.file
if (-not (Test-Path $apk)) { throw "staged APK missing: $apk (run release.ps1 first)" }
$sha = (Get-FileHash $apk -Algorithm SHA256).Hash.ToLower()
if ($sha -ne $v.sha256) { throw 'version.json SHA-256 does not match the staged APK - re-run release.ps1' }

$tmp = Join-Path $env:TEMP "fareguard-publish-$ver"
New-Item -ItemType Directory -Force $tmp | Out-Null
Copy-Item $apk (Join-Path $tmp 'FareGuard.apk') -Force
Copy-Item "$apk.sha256" (Join-Path $tmp 'FareGuard.apk.sha256') -Force

# Pages first (a release needs a commit to tag), then the release.
# Commits are authored as "Fare Guard" with a GitHub noreply address
# (repo-local git config) so no personal name or email goes public.
git add index.html privacy.html version.json README.md .gitignore publish.ps1 logo.png apple-touch-icon.png favicon-64.png
git commit -m "Release $ver"
git push -u origin main
if ($LASTEXITCODE -ne 0) { throw 'git push failed' }

$notes = "Fare Guard $ver (beta).`n`nInstall or update: open https://fare-guard.github.io/ on your phone.`n`nSHA-256 of FareGuard.apk: $sha"
& $gh release create "v$ver" --repo $Repo --target main --title "Fare Guard $ver (beta)" --notes $notes `
  (Join-Path $tmp 'FareGuard.apk') (Join-Path $tmp 'FareGuard.apk.sha256')
if ($LASTEXITCODE -ne 0) { throw 'gh release create failed' }
Write-Output "PUBLISHED v$ver - https://fare-guard.github.io/"
