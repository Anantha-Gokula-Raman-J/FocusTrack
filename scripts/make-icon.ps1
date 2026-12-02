param([string]$Out, [string]$PreviewDir)
# FocusTrack "Day planner" icon: ink squircle, paper check-in ring with a
# marigold "now" dot at its leading end, paper check mark inside.
# Each size is drawn natively (no downscaling) so 16-24 px stay crisp.
Add-Type -AssemblyName System.Drawing
$ink = [System.Drawing.Color]::FromArgb(255, 0x1E, 0x2A, 0x44)
$paper = [System.Drawing.Color]::FromArgb(255, 0xF3, 0xF5, 0xF8)
$marigold = [System.Drawing.Color]::FromArgb(255, 0xE8, 0xA3, 0x17)
$sizes = 16, 20, 24, 32, 40, 48, 64, 128, 256
$pngs = @()
foreach ($px in $sizes) {
  $bmp = New-Object System.Drawing.Bitmap $px, $px, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.PixelOffsetMode = 'HighQuality'
  $g.Clear([System.Drawing.Color]::Transparent)
  $k = $px / 256.0
  $small = $px -le 24
  # Squircle background.
  $m = 8 * $k; $w = $px - 2 * $m; $r = 60 * $k
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $path.AddArc($m, $m, 2 * $r, 2 * $r, 180, 90)
  $path.AddArc($m + $w - 2 * $r, $m, 2 * $r, 2 * $r, 270, 90)
  $path.AddArc($m + $w - 2 * $r, $m + $w - 2 * $r, 2 * $r, 2 * $r, 0, 90)
  $path.AddArc($m, $m + $w - 2 * $r, 2 * $r, 2 * $r, 90, 90)
  $path.CloseFigure()
  $g.FillPath((New-Object System.Drawing.SolidBrush $ink), $path)
  # Check-in ring: 300 degrees from 12 o'clock, clockwise.
  $ringR = if ($small) { 74 } else { 70 }
  $stroke = if ($small) { 34 } else { 22 }
  $pen = New-Object System.Drawing.Pen $paper, ($stroke * $k)
  $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
  $c = 128 * $k; $rr = $ringR * $k
  $start = -90; $sweep = 290
  $g.DrawArc($pen, $c - $rr, $c - $rr, 2 * $rr, 2 * $rr, $start, $sweep)
  # Marigold "now" dot at the ring's leading end.
  $a = ($start + $sweep) * [Math]::PI / 180
  $dotBase = if ($small) { 30 } else { 24 }
  $dotR = $dotBase * $k
  $dx = $c + $rr * [Math]::Cos($a); $dy = $c + $rr * [Math]::Sin($a)
  $g.FillEllipse((New-Object System.Drawing.SolidBrush $marigold), $dx - $dotR, $dy - $dotR, 2 * $dotR, 2 * $dotR)
  # Check mark (dropped at tray sizes, where it would blur into the ring).
  if (-not $small) {
    $cp = New-Object System.Drawing.Pen $paper, (20 * $k)
    $cp.StartCap = 'Round'; $cp.EndCap = 'Round'; $cp.LineJoin = 'Round'
    $pts = [System.Drawing.PointF[]]@(
      (New-Object System.Drawing.PointF (96 * $k), (130 * $k)),
      (New-Object System.Drawing.PointF (118 * $k), (153 * $k)),
      (New-Object System.Drawing.PointF (162 * $k), (106 * $k)))
    $g.DrawLines($cp, $pts)
  }
  $g.Dispose()
  $ms = New-Object System.IO.MemoryStream
  $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
  if ($PreviewDir) { $bmp.Save((Join-Path $PreviewDir "icon-$px.png"), [System.Drawing.Imaging.ImageFormat]::Png) }
  $bmp.Dispose()
  $pngs += , @($px, $ms.ToArray())
}
# ICO container with PNG-compressed entries.
$fs = [System.IO.File]::Create($Out)
$bw = New-Object System.IO.BinaryWriter $fs
$bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$pngs.Count)
$offset = 6 + 16 * $pngs.Count
foreach ($p in $pngs) {
  $d = if ($p[0] -ge 256) { 0 } else { $p[0] }
  $bw.Write([byte]$d); $bw.Write([byte]$d); $bw.Write([byte]0); $bw.Write([byte]0)
  $bw.Write([UInt16]1); $bw.Write([UInt16]32)
  $bw.Write([UInt32]$p[1].Length); $bw.Write([UInt32]$offset)
  $offset += $p[1].Length
}
foreach ($p in $pngs) { $bw.Write($p[1]) }
$bw.Close()
"Wrote $Out ($($pngs.Count) sizes)"
