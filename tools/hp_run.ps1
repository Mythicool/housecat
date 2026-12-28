# Lies on the second computer as C:/offload/housecat/run.ps1. tools/hp.sh brings it there and calls it through ssh.
#   run.ps1 -Prepare -Dir <folder of this call>           unpacks the files, registers the classes, makes the bodies when a shape has changed
#   run.ps1 -Dir .. -Tag .. -Secs .. -Line "<arguments>"  plays one test. -Win with a window, -Keep goes on after a script error
param([string]$Dir, [string]$Tag = 'prepare', [int]$Secs = 200, [string]$Line, [int]$Places = 5, [int]$Fps = 60, [string]$Size = '640x360', [switch]$Win, [switch]$Keep, [switch]$First, [switch]$Prepare)
$far = 'C:/offload/housecat'
$exe = (Get-ChildItem $far/godot/*_console.exe | Select-Object -Last 1).FullName
(Get-Process -Id $PID).PriorityClass = 'BelowNormal'          # somebody works on this computer, too. The games inherit it
$gate = [System.Threading.Mutex]::new($false, 'Global\housecat_start')
$stop = { param($after, $dir, $mark) Start-Sleep $after; Get-CimInstance Win32_Process -Filter "Name like 'Godot%'" | Where-Object { $_.CommandLine -and $_.CommandLine.Contains("$dir/") -and $_.CommandLine.EndsWith($mark) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction Ignore }; 'over' }

# With a window a whole house reserves up to 5.5 GB over there, because what the small card (2 GB) cannot hold lies in memory. Without one it is about 1 to 2.4 GB.
# -First and every preparation go before all others that wait: they leave a file with their number
function Wait-Place([int]$most, [double]$needs) {
	$came = Get-Date
	if ($First) { Set-Content "$far/first_$PID" '' }
	while ($true) {
		$ahead = if ($First) { 0 } else { @(Get-ChildItem "$far/first_*" -ErrorAction Ignore | Where-Object { $file = $_; Get-Process -Id ([int]$file.Name.Substring(6)) -ErrorAction Ignore | Where-Object { $_.ProcessName -eq 'pwsh' -and $_.StartTime -le $file.LastWriteTime } }).Count }          # Windows gives the number of a dead one to somebody else
		try { [void]$gate.WaitOne() } catch [System.Threading.AbandonedMutexException] {}
		$runs = @(Get-Process -Name 'Godot_v*_win64' -ErrorAction Ignore).Count
		$free = (Get-CimInstance Win32_OperatingSystem).FreeVirtualMemory / 1MB
		$last = if (Test-Path "$far/last_start") { ((Get-Date) - (Get-Item "$far/last_start").LastWriteTime).TotalSeconds } else { 99 }          # the game before this one has to take its memory first
		$grow = 0.0          # what games younger than 90 s may still take: one was seen at 6.5 GB
		Get-Process -Name 'Godot_v*_win64' -ErrorAction Ignore | Where-Object { ((Get-Date) - $_.StartTime).TotalSeconds -lt 90 } | ForEach-Object { $grow += [math]::Max(0, 6.5 - $_.PrivateMemorySize64 / 1GB) }
		$room = $free - $grow - 4          # 4 GB always stay free for the one who works on this computer
		$go = $ahead -eq 0 -and $last -gt 3 -and $runs -lt $most -and $room -gt $(if ($runs) { $needs + 2 } else { 3 })
		if ($go) { Set-Content "$far/last_start" $PID; Remove-Item "$far/first_$PID" -ErrorAction Ignore }
		$gate.ReleaseMutex()
		if ($go) { break }
		Start-Sleep -Milliseconds 500
	}
	$s = [int]((Get-Date) - $came).TotalSeconds
	if ($s -gt 3) { "(waited $s s for a place on the HP)" }
}

# Plays and prints everything.
function Start-Game([string[]]$first, [string[]]$words, [string]$mark, [int]$secs) {
	$script:shapes = $false
	$let = @{ bad = $false }
	$dog = Start-ThreadJob $stop -ArgumentList $secs, $Dir, $mark
	$t0 = Get-Date
	& $exe @first --path "$Dir/game" -- @words $mark 2>&1 | ForEach-Object {
		"$_"
		if (-not $let.bad -and "$_" -match "storage_buffer_create' on a null") { $script:shapes = $true; $let.bad = $true; Start-ThreadJob $stop -ArgumentList 1, $Dir, $mark | Out-Null }
		if (-not $let.bad -and -not $Keep -and "$_" -match 'SCRIPT ERROR|SHADER ERROR|Parse Error|Failed to load script') { $let.bad = $true; Start-ThreadJob $stop -ArgumentList 2, $Dir, $mark | Out-Null }
	}
	$script:code = $LASTEXITCODE
	if ($dog.State -eq 'Completed') { "RESULT BAD, the time is over ($secs s)" }
	"[exit $($script:code) after $([int]((Get-Date) - $t0).TotalSeconds) s]"
}

if ($Prepare) {
	New-Item -ItemType Directory -Force "$Dir/game", "$far/baked" | Out-Null
	foreach ($t in 'base.tgz', 'mine.tgz') { if (Test-Path "$Dir/$t") { tar -xzf "$Dir/$t" -C $Dir; Remove-Item "$Dir/$t" } }
	Get-ChildItem "$far/runs" -Directory | Sort-Object CreationTime -Descending | Select-Object -Skip 6 | Where-Object { $_.CreationTime -lt (Get-Date).AddHours(-1) } | Remove-Item -Recurse -Force -ErrorAction Ignore
	& $exe --headless --path "$Dir/game" --import 2>&1 | Where-Object { "$_" -match 'ERROR|error' } | Select-Object -First 12
	# the texts that a body depends on. When one is missing here, the test finds out and plays once more with a window
	$sum = Get-ChildItem "$Dir/game/shaders", "$Dir/game/src/gen" -Recurse -File -Include *.gdshaderinc, *.gd | Sort-Object FullName | Get-FileHash -Algorithm MD5 | ForEach-Object Hash
	$sum += Get-ChildItem "$Dir/game/src" -Recurse -File -Include *make*.gd, cat_body*.gd, human_body*.gd | Sort-Object FullName | Get-FileHash -Algorithm MD5 | ForEach-Object Hash
	$id = [BitConverter]::ToString([Security.Cryptography.MD5]::HashData([Text.Encoding]::ASCII.GetBytes($sum -join ''))).Replace('-', '').Substring(0, 16)
	if (-not (Test-Path "$far/baked/$id")) {
		$First = $true
		Wait-Place 6 4.5
		$t = Get-Date
		$said = Start-Game @('--resolution', '320x180', '--audio-driver', 'Dummy') @('--auto=t_boot', '--ui', '--mind') "--tag=$Tag" 260
		$said | Where-Object { $_ -match 'ERROR|RESULT|FAIL' } | Select-Object -First 12
		if ($said -match '^RESULT ok') { New-Item -ItemType File -Force "$far/baked/$id" | Out-Null }
		"(bodies made in $([int]((Get-Date) - $t).TotalSeconds) s)"
	}
	exit 0
}

$words = @($Line -split ' ' | Where-Object { $_ })
$seen = @('--resolution', $Size, '--audio-driver', 'Dummy', '--fixed-fps', "$Fps")
if ($Win) {
	New-Item -ItemType Directory -Force "$Dir/shots" | Out-Null
	Wait-Place 3 4.5
	Start-Game $seen $words "--tag=$Tag" $Secs
} else {
	Wait-Place $Places 1.5
	Start-Game @('--headless', '--fixed-fps', "$Fps") $words "--tag=$Tag" $Secs
	if ($shapes) {
		'(a body was missing in the cache: once more, with a window)'
		Wait-Place 3 4.5
		Start-Game $seen $words "--tag=$Tag" $Secs
	}
}
exit $code
