# Adds the spoken voice-over to docs/media/focustrack-demo.mp4.
# Speech comes from the offline Windows voices (System.Speech), so nothing
# leaves the PC. Each line of docs/media/demo-narration.txt is spoken at its
# start time; a line too long for its window is spoken faster (up to -MaxRate),
# never cut. The GIF stays silent (GIFs carry no audio).
param(
  [string]$Video = 'docs/media/focustrack-demo.mp4',
  [string]$Narration = 'docs/media/demo-narration.txt',
  [string]$Voice = 'Microsoft Zira Desktop',
  [int]$Rate = 0,
  [int]$MaxRate = 3
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
Push-Location $root
try {
  $ffmpeg = (Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
  if (-not $ffmpeg) { throw 'ffmpeg not found on PATH.' }
  if (-not (Test-Path -LiteralPath $Video)) { throw "Video not found: $Video (run scripts/demo-video.ps1 first)." }
  Add-Type -AssemblyName System.Speech
  $work = Join-Path $root 'work/demo/voice'
  New-Item -ItemType Directory -Force $work | Out-Null
  Get-ChildItem $work -Filter '*.wav' -ErrorAction SilentlyContinue | Remove-Item

  $lines = Get-Content -LiteralPath $Narration -Encoding UTF8 |
    Where-Object { $_.Trim() -and -not $_.TrimStart().StartsWith('#') }
  $clips = @()
  $index = 0
  foreach ($line in $lines) {
    $parts = $line -split '\|', 3
    if ($parts.Count -ne 3) { throw "Bad narration line: $line" }
    $start = [double]$parts[0].Trim()
    $end = [double]$parts[1].Trim()
    $text = $parts[2].Trim()
    $index++
    $file = Join-Path $work ('{0:D2}.wav' -f $index)
    $speakRate = $Rate
    while ($true) {
      $speech = New-Object System.Speech.Synthesis.SpeechSynthesizer
      try {
        $speech.SelectVoice($Voice)
        $speech.Rate = $speakRate
        $format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo 24000, ([System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen), ([System.Speech.AudioFormat.AudioChannel]::Mono)
        $speech.SetOutputToWaveFile($file, $format)
        $speech.Speak($text)
      } finally { $speech.Dispose() }
      $bytes = (Get-Item -LiteralPath $file).Length - 44
      $seconds = $bytes / (24000 * 2)
      if ($start + $seconds -le $end -or $speakRate -ge $MaxRate) { break }
      $speakRate++
    }
    $over = [math]::Round($start + $seconds - $end, 2)
    $note = if ($over -gt 0) { " (runs $over s past its window)" } else { '' }
    '{0,5:N1}s  {1,4:N1}s long  rate {2}{3}  {4}' -f $start, $seconds, $speakRate, $note, $text
    $clips += [pscustomobject]@{ File = $file; Start = $start }
  }

  # Place every clip at its start time, mix, and mux with the untouched video.
  $inputs = @('-y', '-v', 'error', '-i', $Video)
  $filters = @()
  $labels = ''
  for ($i = 0; $i -lt $clips.Count; $i++) {
    $inputs += @('-i', $clips[$i].File)
    $ms = [int]($clips[$i].Start * 1000)
    $filters += "[$($i + 1):a]adelay=${ms}:all=1,aformat=sample_rates=48000:channel_layouts=stereo[v$i]"
    $labels += "[v$i]"
  }
  $filters += "${labels}amix=inputs=$($clips.Count):normalize=0:dropout_transition=0,loudnorm=I=-16:TP=-1.5:LRA=11,apad[voice]"
  $out = Join-Path $work 'focustrack-demo-voice.mp4'
  & $ffmpeg @inputs -filter_complex ($filters -join ';') -map 0:v -map '[voice]' `
    -c:v copy -c:a aac -b:a 128k -ar 48000 -shortest -movflags +faststart $out
  if ($LASTEXITCODE -ne 0) { throw "ffmpeg (voice mix) failed with exit code $LASTEXITCODE" }
  Move-Item -Force -LiteralPath $out -Destination $Video
  '{0}: {1:N2} MB with voice-over ({2} lines, voice {3})' -f $Video, ((Get-Item $Video).Length / 1MB), $clips.Count, $Voice
} finally { Pop-Location }
