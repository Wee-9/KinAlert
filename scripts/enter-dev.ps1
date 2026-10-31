param([string]$NodeBin = '', [string]$FlutterSdk = '')
$projectRoot = Split-Path -Parent $PSScriptRoot
$taskNodeBin = $NodeBin
if (-not $taskNodeBin) {
  $taskPinnedNode = Join-Path $projectRoot '.tools\node24\node-v24.22.1-win-x64'
  $taskSystemNode = Get-Command node.exe -ErrorAction SilentlyContinue
  if (Test-Path -LiteralPath (Join-Path $taskPinnedNode 'node.exe')) { $taskNodeBin = $taskPinnedNode }
  elseif ($taskSystemNode) { $taskNodeBin = Split-Path -Parent $taskSystemNode.Source }
}
$taskFlutterBin = if ($FlutterSdk) { Join-Path $FlutterSdk 'bin' } else { 'D:\Flutter\flutter\bin' }
if (-not $FlutterSdk -and -not (Test-Path -LiteralPath (Join-Path $taskFlutterBin 'flutter.bat'))) {
  $taskSystemFlutter = Get-Command flutter.bat -ErrorAction SilentlyContinue
  if ($taskSystemFlutter) { $taskFlutterBin = Split-Path -Parent $taskSystemFlutter.Source }
}
if (-not $taskNodeBin -or -not (Test-Path -LiteralPath (Join-Path $taskNodeBin 'node.exe'))) { throw 'Install Node 24.22.1 or pass -NodeBin. See docs/development.md.' }
if (-not (Test-Path -LiteralPath (Join-Path $taskFlutterBin 'flutter.bat'))) { throw 'Install Flutter 3.47.1 or pass -FlutterSdk. See docs/development.md.' }
$taskNodeVersion = & (Join-Path $taskNodeBin 'node.exe') -p 'process.versions.node'
if ($taskNodeVersion -ne '24.22.1') { throw "Node 24.22.1 required; found $taskNodeVersion. Pass -NodeBin for the pinned version." }
$env:Path = "$taskNodeBin;$taskFlutterBin;" + $env:Path
$env:PUB_CACHE = Join-Path $projectRoot '.tools\pub-cache'
Write-Output 'KinAlert development tools enabled for this terminal: Flutter 3.47.1 / Node 24.22.1'
