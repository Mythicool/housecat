# Start one local worker pair without keeping a terminal window open.
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$runtime = Join-Path $project 'build\ideas-runner'
$node = (Get-Command node.exe -CommandType Application | Select-Object -First 1).Source
New-Item -ItemType Directory -Path $runtime -Force | Out-Null
$runner = Join-Path $PSScriptRoot 'loop.mjs'
$state = @(& $node $runner status)
if ($LASTEXITCODE -ne 0) { throw 'Could not verify the current runner.' }
if ($state[0] -like 'Running,*') { $state; return }
$process = Start-Process -FilePath $node -ArgumentList @('tools/ideas/loop.mjs','run') -WorkingDirectory $project -WindowStyle Hidden -RedirectStandardError (Join-Path $runtime 'startup.log') -PassThru
Start-Sleep -Seconds 2
if ($process.HasExited) { throw (Get-Content -LiteralPath (Join-Path $runtime 'startup.log') -Raw) }
& $node $runner status
