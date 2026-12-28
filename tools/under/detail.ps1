# Local editor checks for the working tree. Keep the renderer in the project queue
# and reuse a private cache across runs without loading the player's settings.
param([ValidateSet("all","look","tour","check","logic","cost","pace","batches","cliffs","details","gallery","storm","audio","lost","metal","return","boot","vinyl","metro","floor","sheets","crossing","bridge","organ","scale","updraft","marble","vase","fittings","spill","china","push","keys","fluff","slipper","sleeper","record","jacket","thread","wool","release","knitting","dunes","mend","pleats","bindings","reels","fringe")][string]$Stage = "all")
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location -LiteralPath $root
$bash = Join-Path $env:ProgramFiles 'Git\bin\bash.exe'
$env:APPDATA = Join-Path $root 'build\under-detail26\roaming'
$out = Join-Path $root 'shots\under-detail26'
New-Item -ItemType Directory -Force -Path $env:APPDATA,$out | Out-Null
$failedRuns = [System.Collections.Generic.List[string]]::new()

# QA only. Reuse the rendered frames without opening another game window.
if ($Stage -eq "sheets") {
    Set-Location -LiteralPath $out
    foreach ($tag in "details", "floor", "metro") {
        $log = "$tag/gd_$tag.log"
        if (!(Select-String -LiteralPath $log -Quiet -Pattern '^RESULT ok') -or
            (Select-String -LiteralPath $log -Quiet -Pattern '^(SCRIPT |SHADER )?ERROR:|^ERROR [0-9]+:')) {
            throw "Review $log before making the sheets."
        }
    }
    function New-UnderSheet([string]$Name, [string[]]$Frames) {
        $images = foreach ($frame in $Frames) {
            $tag, $stem = $frame.Split('/')
            $file = "$tag/under/$stem.jpg"
            if (!(Test-Path -LiteralPath $file)) { throw "Missing $file. Run the $tag stage." }
            $file
        }
        $rows = $Frames.Count / 2
        & magick montage @images -tile "2x$rows" -geometry "800x450+2+2" -background "#181611" -quality 94 "$Name.jpg"
        if ($LASTEXITCODE -ne 0) { throw "Could not make $Name.jpg" }
        Write-Output "$out\$Name.jpg"
    }
    New-UnderSheet suitcase @("floor/look_case", "floor/look_steps", "details/look_grip", "details/look_lock")
    New-UnderSheet arrival @("details/look_sleeve", "floor/look_steps", "details/look_back", "details/look_near", "details/look_grille", "details/look_latch")
    New-UnderSheet cartons @("floor/look_north", "floor/look_south", "floor/look_steps", "floor/look_ticket")
    New-UnderSheet floorboards @("floor/look_boards", "floor/look_nails", "floor/look_dust", "floor/look_hem")
    & magick metro/under/metro_near.jpg -crop 640x360+0+0 +repage -quality 96 metro/under/metro_bob.jpg
    if ($LASTEXITCODE -ne 0) { throw "Could not extract a close-up of the weight." }
    New-UnderSheet metronome @("metro/metro_bob", "metro/metro_pin", "metro/metro_thread", "metro/metro_label")
    exit 0
}

function Invoke-HallTest([string]$Tag, [string]$Test, [string]$Cases, [string[]]$Options, [switch]$Quiet) {
    $env:TAG = $Tag
    $env:SHOT_DIR = (Join-Path $out $Tag).Replace('\','/')
    New-Item -ItemType Directory -Force -Path $env:SHOT_DIR | Out-Null
    $env:QUIET = if ($Quiet) { '1' } else { $null }
    $size = if ($Quiet) { '1920x1080' } else { '1440x810' }
    $params = @("--auto=$Test","--dir=$env:SHOT_DIR","--life=detail26_$Tag","--fresh","--fps=0") + $Options
    if ($Cases) { $params += "--only=$Cases" }
    Write-Output "Running $Test $Cases at $size"
    & $bash tools/gd.sh 620 --audio-driver Dummy --resolution $size res://under.tscn -- @params
    $exit = $LASTEXITCODE
    $log = Join-Path $env:SHOT_DIR "gd_$Tag.log"
    # A failed GPU compilation can otherwise leave the game running with a
    # missing surface and every physics assertion still passing.
    if ($exit -ne 0 -or !(Test-Path -LiteralPath $log) -or
        !(Select-String -LiteralPath $log -Quiet -Pattern '^RESULT ok') -or
        (Select-String -LiteralPath $log -Quiet -Pattern '^(SCRIPT |SHADER )?ERROR:|^ERROR [0-9]+:')) {
        $failedRuns.Add($Tag)
        Write-Warning "Review $log"
    }
}

if ($Stage -in @("all","check")) {
    & $bash tools/check.sh
    if ($LASTEXITCODE -ne 0) { $failedRuns.Add("check") }
}
$small = @("--mods=core,gen,house,props,cat")
$full = @("--ui","--mind")
if ($Stage -eq "reels") {
    Invoke-HallTest reels t_under_spire "bridge,film" ($small + "--view=cotton,ply,plinth")
}
if ($Stage -eq "fringe") {
    Invoke-HallTest fringe t_under_spire "crown,film" ($small + "--view=tassel,cord,crown,cotton,ply,plinth")
}
if ($Stage -eq "bindings") {
    Invoke-HallTest bindings t_under_spire "film" ($small + "--view=guide,cup,nap,books,pages,plinth,room")
}
if ($Stage -eq "pleats") {
    Invoke-HallTest pleats t_under_look "film" ($small + "--view=near,grille,latch,pleats")
}
if ($Stage -in @("all","look","details")) {
    Invoke-HallTest details t_under_look "shell,air,film" ($small + "--view=near,grille,latch,lights,back,sleeve,steps,case,grip,lock,keyway,lacing,north,south,ticket,game")
}
if ($Stage -in @("all","look","gallery")) {
    Invoke-HallTest gallery t_under_all "look" $small
}
if ($Stage -in @("all","look","cliffs")) {
    Invoke-HallTest cliffs t_under_cliffs "cliffs,film" $small
}
if ($Stage -in @("all","look","vinyl")) {
    Invoke-HallTest vinyl t_under_vinyl "coins,look" ($small + "--bearings=1")
}
if ($Stage -in @("all","look","metro")) {
    Invoke-HallTest metro t_under_metronome "swing,ride,look,near" $small
}
if ($Stage -eq "marble") {
    Invoke-HallTest marble t_under_cliffs "glass" $small
}
if ($Stage -eq "fittings") {
    Invoke-HallTest fittings t_under_cliffs "fittings,glass" $small
}
if ($Stage -eq "updraft") {
    Invoke-HallTest updraft t_under_dunes "rise" $small
}
if ($Stage -eq "organ") {
    Invoke-HallTest organ t_under_dunes "organ,look" ($small + "--views=c")
}
if ($Stage -eq "scale") {
    # Each trial drops real weights and leaves them in the pans. Start
    # the vase on an empty balance, as required by t_under_cliffs.
    Invoke-HallTest scale t_under_cliffs "light,film" $small
}
if ($Stage -in @("scale","vase")) {
    Invoke-HallTest vase t_under_cliffs "flat" $small
}
if ($Stage -eq "crossing") {
    Invoke-HallTest crossing t_under_metronome "crossing" $small
}
if ($Stage -eq "bridge") {
    Invoke-HallTest bridge t_under_spire "bridge,film" ($small + "--view=bridge,side,plinth,room,passage,books,tin,crown,lamp,eye,cotton,ply,draughts,tassel,cord,pages,lid,moon,enamel,pins,felt")
}
if ($Stage -in @("all","look","floor")) {
    Invoke-HallTest floor t_under_look "feet,film" ($small + "--view=steps,case,north,south,ticket,boards,nails,dust,hem,hem_north,hem_south")
}
if ($Stage -in @("all","boot")) {
    Invoke-HallTest boot t_boot "" $full
}
if ($Stage -in @("all","tour")) {
    Invoke-HallTest tour t_under_tour "" $full
}
if ($Stage -in @("all","cost")) {
    Invoke-HallTest cost t_under_tour "cost" $full -Quiet
}
if ($Stage -eq "pace") {
    Invoke-HallTest pace t_under_tour "pace" $full -Quiet
}
if ($Stage -eq "batches") {
    Invoke-HallTest batches t_under_batches "" ($small + "--tufts=1")
}
if ($Stage -eq "metal") {
    Invoke-HallTest metal t_under_lost "five" $full
}
if ($Stage -in @("all","logic","lost")) {
    Invoke-HallTest lost t_under_lost "door,five,home,save" $full
}
if ($Stage -in @("all","logic","return")) {
    Invoke-HallTest return t_under_return "" $full
}
if ($Stage -eq "china") {
    Invoke-HallTest china t_under_cliffs "china" $small
}
if ($Stage -eq "push") {
    Invoke-HallTest push t_under_cliffs "push" $small
}
if ($Stage -eq "spill") {
    Invoke-HallTest spill t_under_storm "spill" $small
}
if ($Stage -eq "keys") {
    Invoke-HallTest keys t_under_storm "keys,ring,look" $small
}
if ($Stage -eq "fluff") {
    Invoke-HallTest fluff t_under_bunnies "one,look" ($small + "--tufts=1")
}
if ($Stage -eq "slipper") {
    Invoke-HallTest slipper t_under_bunnies "drive,look" ($small + "--heel=1")
}
if ($Stage -eq "sleeper") {
    Invoke-HallTest sleeper t_under_bunnies "sleeper,poses" ($small + "--pose=snooze,loaf")
}
if ($Stage -eq "record") {
    Invoke-HallTest record t_under_bunnies "pan" ($small + "--label=1")
}
if ($Stage -eq "jacket") {
    Invoke-HallTest jacket t_under_spire "bridge,film" ($small + "--view=jacket,opening,edgeprint,landing,lead,paint,rubber,scale,measure,fold,bearing,end")
}
if ($Stage -in @("thread","wool")) {
    $cases = if ($Stage -eq "thread") { "look" } else { "velvet,ball,release,look" }
    Invoke-HallTest $Stage t_under_welcome $cases ($small + "--view=thread,bight,tail,ridge,turn,held,range,turns,nest")
}
if ($Stage -eq "release") {
    Invoke-HallTest release t_under_welcome "release" $small
}
if ($Stage -eq "knitting") {
    Invoke-HallTest knitting t_under_dunes "look" ($small + "--views=knitting")
}
if ($Stage -eq "mend") {
    Invoke-HallTest mend t_under_dunes "look" ($small + "--views=e")
}
if ($Stage -eq "dunes") {
    Invoke-HallTest dunes t_under_dunes "dunes,bounce,sun,look" ($small + "--views=be,sun")
}
if ($Stage -in @("all","logic","storm")) {
    Invoke-HallTest storm t_under_storm "ride,rain,leave,claims,back" $small
}
if ($Stage -in @("all","logic","audio")) {
    Invoke-HallTest audio t_under_sound "machines,quiet" @("--mods=core,gen,house,props,cat,audio")
}
if ($failedRuns.Count) {
    Write-Warning "Runs requiring review $($failedRuns -join ', ')"
    exit 1
}
