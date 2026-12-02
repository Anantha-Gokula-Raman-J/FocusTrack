param(
  [ValidateSet('prompts','settings','reports','storage','windows','ui','release','naming','architecture')]
  [string]$Task = 'architecture'
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$required=@('README','index','product','architecture','edge-cases','verification','features')
$features=if($Task -eq 'architecture'){@('prompts','settings','reports','storage','windows','ui','release','naming')}else{@($Task)}
foreach($name in ($required+$features | Select-Object -Unique)){
  Write-Output ("--- docs/specs/{0}.md ---" -f $name)
  Get-Content -LiteralPath (Join-Path $root "docs/specs/$name.md")
}
# Module specs (code-level flows) to open next; printed as paths so agents read only what they need.
$modules=@{
  prompts=@('application/prompt-workflow.md','application/tasks.md','presentation/popup.md','presentation/overview-todo.md','platform/windows-channel.md')
  settings=@('application/preferences.md','presentation/preferences-view.md','platform/windows-runner.md')
  reports=@('application/navigation-reports.md','presentation/reports-view.md','domain/report-formatter.md')
  storage=@('data/activity-store.md','data/legacy-migration.md','domain/entities-contract.md','app/bootstrap.md')
  windows=@('platform/windows-channel.md','platform/windows-runner.md')
  ui=@('presentation/workspace-shell.md','presentation/overview-todo.md','presentation/popup.md')
  release=@('tooling/packaging.md','tooling/verification-scripts.md')
  naming=@('data/legacy-migration.md','platform/windows-runner.md','tooling/verification-scripts.md')
}
$paths=if($Task -eq 'architecture'){@('app','application','domain','data','platform','presentation','tooling' | ForEach-Object {"$_/common/README.md"})}else{$modules[$Task]}
Write-Output '--- module specs to open next (Entry Points + Data Flows first) ---'
foreach($p in $paths){Write-Output ("docs/specs/{0}" -f $p)}
