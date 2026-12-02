param([string]$FlutterSdk,[switch]$Coverage,[switch]$Diagnostics)
# End-to-end journeys (integration_test/) on the Windows desktop embedder.
# The tests use temp data roots and a mocked focustrack/windows channel, but
# the Debug test runner still holds the single-instance mutex and is
# installed by CMake, so two guards run first.
# -Coverage also runs the unit/widget suite with coverage and prints the
# per-file table (scripts/coverage.ps1 -Check: domain/data/application >= 90%,
# presentation >= 80%).
$ErrorActionPreference='Stop'
. "$PSScriptRoot/flutter-environment.ps1"
$FlutterSdk=Resolve-FlutterSdk -FlutterSdk $FlutterSdk
$root=Split-Path $PSScriptRoot -Parent
Push-Location $root
try {
  # A running FocusTrack (or Daymark) owns the mutex: the test runner would
  # show "already running" and exit, and must never run beside real data.
  foreach($name in 'Local\FocusTrackActivityTracker','Local\DaymarkActivityTracker'){
    $mutex=$null
    if([System.Threading.Mutex]::TryOpenExisting($name,[ref]$mutex)){
      $mutex.Dispose()
      throw 'FocusTrack is running. Quit it from the tray menu before running the end-to-end tests.'
    }
  }
  # A CMake cache with a pinned install prefix (for example from a manual
  # configure with -DCMAKE_INSTALL_PREFIX=...\Release) makes the Debug test
  # build install over runner/Release, which the local launcher starts.
  $cache=Join-Path $root 'build/windows/x64/CMakeCache.txt'
  if(Test-Path -LiteralPath $cache){
    $line=Select-String -LiteralPath $cache -Pattern '^CMAKE_INSTALL_PREFIX:PATH=(.*)$' | Select-Object -First 1
    if($line -and $line.Matches[0].Groups[1].Value -ne '$<TARGET_FILE_DIR:focustrack>'){
      throw ("CMake install prefix is pinned to '{0}'; the Debug test build would overwrite it. " +
        "Reset it with: cmake -U CMAKE_INSTALL_PREFIX -DFLUTTER_TARGET_PLATFORM=windows-x64 -S windows -B build/windows/x64") -f $line.Matches[0].Groups[1].Value
    }
  }
  Set-FlutterToolEnvironment -Root $root
  $flutter=Join-Path $FlutterSdk 'bin/flutter.bat'
  $arguments=@('test','integration_test','-d','windows','--no-pub')
  if($Diagnostics){$arguments+=@('--reporter','expanded')}
  Invoke-CheckedTool -Program $flutter -Arguments $arguments
  if($Coverage){
    Invoke-CheckedTool -Program $flutter -Arguments @('test','--coverage','--no-pub','--concurrency=1')
    & "$PSScriptRoot/coverage.ps1" -Check
  }
  Write-Output 'End-to-end tests passed.'
} finally { Pop-Location }
