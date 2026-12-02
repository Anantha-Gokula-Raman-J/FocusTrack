function Resolve-FlutterSdk {
  param([string]$FlutterSdk)
  if(-not $FlutterSdk){$FlutterSdk=$env:FLUTTER_ROOT}
  if(-not $FlutterSdk){
    $command=Get-Command flutter.bat -ErrorAction SilentlyContinue
    if($command){$FlutterSdk=Split-Path (Split-Path $command.Source -Parent) -Parent}
  }
  if(-not $FlutterSdk -or -not(Test-Path -LiteralPath (Join-Path $FlutterSdk 'bin/flutter.bat'))){
    throw 'Flutter SDK not found. Add flutter/bin to PATH, set FLUTTER_ROOT, or pass -FlutterSdk.'
  }
  return (Resolve-Path -LiteralPath $FlutterSdk).Path
}

# Standard package cache and a project-local TEMP (work/temp).
function Set-FlutterToolEnvironment {
  param([string]$Root)
  $env:PUB_CACHE=Join-Path $env:LOCALAPPDATA 'Pub/Cache'
  $env:TEMP=Join-Path $Root 'work/temp'
  $env:TMP=$env:TEMP
  New-Item -ItemType Directory -Force $env:TEMP | Out-Null
}

# Runs a tool; retries only the known invalid-handle host crash (-1073741816),
# at most three attempts. Any other failure stops immediately.
function Invoke-CheckedTool {
  param([string]$Program,[string[]]$Arguments)
  for($attempt=1;$attempt -le 3;$attempt++){
    & $Program @Arguments
    $result=$LASTEXITCODE
    if($result -eq 0){return}
    if($result -ne -1073741816 -or $attempt -eq 3){
      throw "$Program failed with exit code $result"
    }
    Write-Warning 'Toolchain invalid-handle failure; retrying the same check.'
  }
}
