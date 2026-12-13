# Makes the Windows build (1.21.0): checks every map, exports, then updates the Desktop copy.
# A map mistake (a blocked doorway, a floating prop, a room nobody can reach...) stops the build,
# and so does a map that shows more on one graphics setting than on another (1.28.0, tools/fair_check.gd).
#   powershell -ExecutionPolicy Bypass -File tools/build.ps1 [-NoCopy] [-Godot path] [-Desktop folder]
param(
    [string]$Godot = "",
    [string]$Desktop = "C:\Users\treym\OneDrive\Desktop\Prop Hunt",
    [switch]$NoCopy
)
$root = Split-Path -Parent $PSScriptRoot
if (-not $Godot) { $Godot = "C:\Users\treym\OneDrive\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe" }

Write-Host "Checking the maps (about a minute)..."
$out = cmd /c "`"$Godot`" --headless --path `"$root`" -s tools/map_check.gd 2>&1"
$code = $LASTEXITCODE
$out | Select-String "map check:|SCRIPT ERROR" | ForEach-Object { Write-Host $_.Line }
# The line, not only the exit code: a checker that crashed halfway must stop the build too.
if ($code -ne 0 -or -not ($out -match "map check: OK \(6 maps") -or ($out -match "SCRIPT ERROR")) {
    Write-Host "BUILD STOPPED: fix the map mistakes above first."
    exit 1
}

Write-Host "Comparing Low, Medium and High on every map (about a minute and a half, in windows outside the screen)..."
$dir = Join-Path ([IO.Path]::GetTempPath()) "prophunt_fair_$PID"
New-Item -ItemType Directory -Force $dir | Out-Null
$was = $env:APPDATA
$env:APPDATA = $dir # (never the player's own settings)
$runs = foreach ($m in "0,3", "1,4", "2,5") { # the two slowest maps apart
    $log = Join-Path $dir ("fair_" + $m.Replace(",", "_") + ".log")
    $p = Start-Process $Godot -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError "$log.err" `
        -ArgumentList "--path `"$root`" --windowed --resolution 960x540 --position 4000,4000 -s tools/fair_check.gd -- --maps=$m --out=`"$dir\pictures`""
    $null = $p.Handle # (without this Windows forgets the exit code)
    @{ p = $p; log = $log }
}
$env:APPDATA = $was
$fair = $true
foreach ($r in $runs) {
    if (-not $r.p.WaitForExit(600000)) { Stop-Process -Id $r.p.Id -Force -ErrorAction SilentlyContinue }
    $out = @(Get-Content $r.log -ErrorAction SilentlyContinue) + @(Get-Content "$($r.log).err" -ErrorAction SilentlyContinue)
    $out | Select-String "fair check: (UNFAIR|OK|cannot)|SCRIPT ERROR" | ForEach-Object { Write-Host $_.Line }
    if ($r.p.ExitCode -ne 0 -or -not ($out -match "fair check: OK \(2 maps") -or ($out -match "SCRIPT ERROR")) { $fair = $false }
}
if (-not $fair) {
    Write-Host "BUILD STOPPED: the graphics settings do not show the same things (pictures in $dir\pictures)."
    exit 1
}
Remove-Item -Recurse -Force $dir -ErrorAction SilentlyContinue

$exe = Join-Path $root "builds\PropHunt.exe"
$before = if (Test-Path $exe) { (Get-Item $exe).LastWriteTimeUtc } else { [datetime]::MinValue }
cmd /c "`"$Godot`" --headless --path `"$root`" --export-release `"Windows Desktop`" `"$exe`" 2>&1" | Select-String "ERROR" | ForEach-Object { Write-Host $_.Line }
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $exe) -or (Get-Item $exe).LastWriteTimeUtc -le $before) {
    Write-Host "BUILD FAILED: the export did not write $exe"
    exit 1
}
Write-Host "Exported $exe"
if (-not $NoCopy) {
    $copy = Join-Path $Desktop "PropHunt.exe"
    Copy-Item $exe $copy -Force
    if ((Get-FileHash $exe).Hash -ne (Get-FileHash $copy).Hash) {
        Write-Host "BUILD FAILED: the Desktop copy does not match (is the game running?)"
        exit 1
    }
    Write-Host "Updated $copy"
}
Write-Host "BUILD OK"
exit 0
