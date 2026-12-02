param([string]$Lcov,[switch]$Check)
# Prints line coverage per lib/ file from an lcov.info (no lcov tool needed).
# Files never loaded by a test are listed with 0 lines hit.
# -Check fails when domain/data/application < 90% or presentation < 80%.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if(-not $Lcov){$Lcov=Join-Path $root 'coverage/lcov.info'}
if(-not(Test-Path -LiteralPath $Lcov)){throw "No coverage data at $Lcov. Run flutter test --coverage first."}
$files=@{}
$current=$null
foreach($line in Get-Content -LiteralPath $Lcov){
  if($line -like 'SF:*'){
    $path=$line.Substring(3) -replace '\\','/'
    $index=$path.IndexOf('lib/')
    $current=if($index -ge 0){$path.Substring($index)}else{$path}
    if(-not $files.ContainsKey($current)){$files[$current]=@{}}
  } elseif($line -like 'DA:*' -and $current){
    $parts=$line.Substring(3).Split(',')
    $hits=[int]$parts[1]
    $lineNo=[int]$parts[0]
    # Several test runs may report the same file; a line counts once.
    if(-not $files[$current].ContainsKey($lineNo) -or $hits -gt 0){$files[$current][$lineNo]=$hits}
  } elseif($line -eq 'end_of_record'){$current=$null}
}
Get-ChildItem -Path (Join-Path $root 'lib') -Recurse -Filter *.dart | ForEach-Object {
  $relative='lib/'+($_.FullName.Substring((Join-Path $root 'lib').Length+1) -replace '\\','/')
  if(-not $files.ContainsKey($relative)){$files[$relative]=$null}
}
$failed=@()
$rows=foreach($name in ($files.Keys | Sort-Object)){
  $lines=$files[$name]
  $total=if($lines){$lines.Count}else{0}
  $hit=if($lines){@($lines.Values | Where-Object {$_ -gt 0}).Count}else{0}
  $percent=if($total -gt 0){[math]::Round(100*$hit/$total,1)}else{$null}
  $layer=($name -split '/')[1]
  $target=switch($layer){'domain'{90}'data'{90}'application'{90}'presentation'{80}default{$null}}
  if($Check -and $target -and $total -gt 0 -and $percent -lt $target){$failed+=$name}
  [pscustomobject]@{File=$name;Lines=$total;Hit=$hit;Percent=if($null -eq $percent){'n/a'}else{$percent};Target=$target}
}
$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Output
$allTotal=($rows | Measure-Object -Property Lines -Sum).Sum
$allHit=($rows | Measure-Object -Property Hit -Sum).Sum
if($allTotal -gt 0){Write-Output ("Total: {0}/{1} lines ({2}%)" -f $allHit,$allTotal,[math]::Round(100*$allHit/$allTotal,1))}
if($failed.Count -gt 0){throw ("Below target: "+($failed -join ', '))}
