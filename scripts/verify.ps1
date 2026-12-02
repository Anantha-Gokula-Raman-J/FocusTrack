param([string]$FlutterSdk,[switch]$Build,[switch]$UseJitAnalyzer,[switch]$Diagnostics,[switch]$E2E)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/flutter-environment.ps1"
$FlutterSdk=Resolve-FlutterSdk -FlutterSdk $FlutterSdk
$root=Split-Path $PSScriptRoot -Parent
Push-Location $root
try {
  & "$PSScriptRoot/check-architecture.ps1"
  Set-FlutterToolEnvironment -Root $root
  $flutter=Join-Path $FlutterSdk 'bin/flutter.bat'
  $dart=Join-Path $FlutterSdk 'bin/dart.bat'
  Invoke-CheckedTool -Program $dart -Arguments @('format','--output=none','--set-exit-if-changed','lib','test','integration_test')
  if($UseJitAnalyzer){
    & "$PSScriptRoot/analyze.ps1" -FlutterSdk $FlutterSdk
  } else {
    Invoke-CheckedTool -Program $flutter -Arguments @('analyze','--no-pub')
  }
  $testArguments=@('test','--no-pub','--concurrency=1')
  if($Diagnostics){$testArguments+=@('--reporter','expanded')}
  Invoke-CheckedTool -Program $flutter -Arguments $testArguments
  if($E2E){
    & "$PSScriptRoot/e2e.ps1" -FlutterSdk $FlutterSdk
  }
  if($Build){
    Invoke-CheckedTool -Program $flutter -Arguments @('build','windows','--release','--no-pub','--no-tree-shake-icons')
  }
  Write-Output 'Verification passed.'
} finally { Pop-Location }
