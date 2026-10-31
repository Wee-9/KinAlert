$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'enter-dev.ps1')
$taskRoot=Split-Path -Parent $PSScriptRoot
node --experimental-strip-types --test (Join-Path $PSScriptRoot 'test/*.test.mjs')
if($LASTEXITCODE -ne 0){throw 'Contract regression tests failed'}
node --experimental-strip-types (Join-Path $PSScriptRoot 'check-contracts.mjs')
if($LASTEXITCODE -ne 0){throw 'Contract consistency failed'}
node --experimental-strip-types (Join-Path $taskRoot 'evaluation/evaluate.mjs') --provider rules --split test --output (Join-Path $taskRoot '.tools/qa/rules-current.json')
if($LASTEXITCODE -ne 0){throw 'Offline evaluation failed'}
foreach($taskDir in @('services/api','apps/kinalert/browser')){
 Push-Location (Join-Path $taskRoot $taskDir)
 try { npm.cmd test; if($LASTEXITCODE -ne 0){throw "Tests failed: $taskDir"}; if($taskDir -eq 'services/api'){npm.cmd run check; if($LASTEXITCODE -ne 0){throw 'API type check failed'}} } finally {Pop-Location}
}
& (Join-Path $PSScriptRoot 'build-app.ps1')
