$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'enter-dev.ps1')
$taskRoot=Split-Path -Parent $PSScriptRoot
Push-Location (Join-Path $taskRoot 'apps/kinalert/browser')
try { npm.cmd run build; if($LASTEXITCODE -ne 0){throw 'Browser bundle failed'} } finally { Pop-Location }
Push-Location (Join-Path $taskRoot 'apps/kinalert')
try {
  flutter.bat analyze
  if($LASTEXITCODE -ne 0){throw 'Flutter analyze failed'}
  flutter.bat test
  if($LASTEXITCODE -ne 0){throw 'Flutter tests failed'}
  flutter.bat build web --release --pwa-strategy=none --no-web-resources-cdn
  if($LASTEXITCODE -ne 0){throw 'Flutter build failed'}
} finally { Pop-Location }
