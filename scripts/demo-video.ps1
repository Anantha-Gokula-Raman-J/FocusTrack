# Renders the README demo video from real widgets (test/demo_video_test.dart,
# DEMO_FRAMES=1) and encodes docs/media/focustrack-demo.mp4 and .gif with
# ffmpeg, then adds the offline voice-over (scripts/demo-voiceover.ps1) to the
# MP4. -SkipRender re-encodes the existing work/demo frames; -NoVoice keeps
# the MP4 silent.
param([string]$FlutterSdk,[switch]$SkipRender,[switch]$NoVoice,[int]$GifWidth=960,[int]$GifFps=12,[double]$GifLimitMB=12)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/flutter-environment.ps1"
$root=Split-Path $PSScriptRoot -Parent
Push-Location $root
try {
  $ffmpeg=(Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
  if(-not $ffmpeg){throw 'ffmpeg not found on PATH.'}
  if(-not $SkipRender){
    $FlutterSdk=Resolve-FlutterSdk -FlutterSdk $FlutterSdk
    Set-FlutterToolEnvironment -Root $root
    $flutter=Join-Path $FlutterSdk 'bin/flutter.bat'
    $env:DEMO_FRAMES='1'
    try {
      Invoke-CheckedTool -Program $flutter -Arguments @('test','--no-pub','test/demo_video_test.dart')
    } finally { Remove-Item Env:DEMO_FRAMES -ErrorAction SilentlyContinue }
  }
  $concat='work/demo/frames.ffconcat'
  if(-not(Test-Path -LiteralPath $concat)){throw "No frames to encode: $concat is missing."}
  New-Item -ItemType Directory -Force 'docs/media' | Out-Null
  $mp4='docs/media/focustrack-demo.mp4'
  $gif='docs/media/focustrack-demo.gif'

  # (a) MP4: H.264, yuv420p, CRF 23, constant 30 fps, faststart, 1280x800.
  & $ffmpeg -y -v error -f concat -safe 0 -i $concat `
    -vf 'fps=30,scale=1280:800:flags=lanczos,format=yuv420p' `
    -c:v libx264 -preset slow -crf 23 -r 30 -movflags +faststart -an $mp4
  if($LASTEXITCODE -ne 0){throw "ffmpeg (mp4) failed with exit code $LASTEXITCODE"}
  if(-not $NoVoice){ & (Join-Path $PSScriptRoot 'demo-voiceover.ps1') -Video $mp4 }

  # (b) GIF: palettegen/paletteuse; shrink fps, then width, until under the limit.
  $attempts=@(@($GifFps,$GifWidth),@(10,$GifWidth),@(10,800),@(8,800),@(8,720))
  $chosen=$null
  foreach($attempt in $attempts){
    $fps=$attempt[0]; $width=$attempt[1]
    $filter="fps=$fps,scale=${width}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=256:stats_mode=diff[p];[b][p]paletteuse=dither=sierra2_4a:diff_mode=rectangle"
    & $ffmpeg -y -v error -f concat -safe 0 -i $concat -filter_complex $filter -loop 0 $gif
    if($LASTEXITCODE -ne 0){throw "ffmpeg (gif) failed with exit code $LASTEXITCODE"}
    $mb=(Get-Item -LiteralPath $gif).Length/1MB
    $chosen="$fps fps, $width px wide"
    if($mb -le $GifLimitMB){break}
    Write-Warning ("GIF at $chosen is {0:N1} MB (limit $GifLimitMB MB); reducing." -f $mb)
  }

  $mp4MB=(Get-Item -LiteralPath $mp4).Length/1MB
  $gifMB=(Get-Item -LiteralPath $gif).Length/1MB
  Write-Output ("MP4: $mp4  {0:N2} MB" -f $mp4MB)
  Write-Output ("GIF: $gif  {0:N2} MB ($chosen)" -f $gifMB)
  if($gifMB -gt $GifLimitMB){Write-Warning "GIF is still over $GifLimitMB MB at the smallest setting."}
  if(Test-Path -LiteralPath 'work/demo/scenes.txt'){Get-Content -LiteralPath 'work/demo/scenes.txt' -Encoding UTF8}
} finally { Pop-Location }
