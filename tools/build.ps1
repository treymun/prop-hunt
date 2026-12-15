# Makes the Windows build (1.21.0): checks every map, exports, then updates the Desktop copy.
# Since 1.31.1 the build is three files: PropHunt.exe and the data packs PropHunt_guns.pck and PropHunt_props.pck (all three go on the release).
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

# 1.31.1: GitHub takes at most 2 GiB a release file, so the guns and the props are data packs of their own beside the
# program (scripts/data_packs.gd). The packs go first: the program carries packs.json, which names them with their SHA-256.
$limit = 2147483648 # (GitHub: every release file under 2 GiB)
$version = (Select-String -Path (Join-Path $root "project.godot") -Pattern '^config/version="(.+)"').Matches[0].Groups[1].Value
$packs = @(
    @{ name = "PropHunt_guns.pck"; preset = "Pack guns"; folder = "assets\guns"; what = "guns" },
    @{ name = "PropHunt_props.pck"; preset = "Pack props"; folder = "assets\props"; what = "props" }
)
$list = @()
foreach ($k in $packs) {
    $file = Join-Path $root "builds\$($k.name)"
    Remove-Item $file, "$file.sha256" -ErrorAction SilentlyContinue
    cmd /c "`"$Godot`" --headless --path `"$root`" --export-pack `"$($k.preset)`" `"$file`" 2>&1" | Select-String "ERROR" | ForEach-Object { Write-Host $_.Line }
    if (-not (Test-Path $file)) {
        Write-Host "BUILD FAILED: the export did not write $file"
        exit 1
    }
    $sha = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
    [IO.File]::WriteAllText("$file.sha256", "$sha`n")
    $probe = (Get-ChildItem (Join-Path $root $k.folder) -Filter *.glb | Sort-Object Name | Select-Object -First 1).Name
    $list += [ordered]@{ name = $k.name; size = (Get-Item $file).Length; sha = $sha; probe = "res://" + $k.folder.Replace("\", "/") + "/" + $probe; what = $k.what }
    Write-Host ("Exported {0} ({1:N0} MB)" -f $k.name, ((Get-Item $file).Length / 1MB))
}
$manifest = [ordered]@{ version = $version; packs = $list } | ConvertTo-Json -Depth 4
[IO.File]::WriteAllText((Join-Path $root "packs.json"), $manifest, (New-Object Text.UTF8Encoding $false))

$exe = Join-Path $root "builds\PropHunt.exe"
$before = if (Test-Path $exe) { (Get-Item $exe).LastWriteTimeUtc } else { [datetime]::MinValue }
cmd /c "`"$Godot`" --headless --path `"$root`" --export-release `"Windows Desktop`" `"$exe`" 2>&1" | Select-String "ERROR" | ForEach-Object { Write-Host $_.Line }
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $exe) -or (Get-Item $exe).LastWriteTimeUtc -le $before) {
    Write-Host "BUILD FAILED: the export did not write $exe"
    exit 1
}
Write-Host ("Exported {0} ({1:N0} MB)" -f $exe, ((Get-Item $exe).Length / 1MB))
foreach ($f in @($exe) + @($packs | ForEach-Object { Join-Path $root "builds\$($_.name)" })) {
    $len = (Get-Item $f).Length
    if ($len -ge $limit) {
        Write-Host "BUILD FAILED: $f is $len bytes, GitHub takes under $limit a file. Give it a pack of its own (export_presets.cfg, the list above)."
        exit 1
    }
    if ($len -gt $limit - 200MB) { Write-Host ("Note: {0} has only {1:N0} MB left under GitHub's limit." -f (Split-Path -Leaf $f), (($limit - $len) / 1MB)) }
}

# A first start with nothing but the program, as after an update from 1.31.0 or a download of PropHunt.exe alone: it has to
# fetch both packs (from tools/release_server.gd here, as it would from GitHub), check them, open them and load every file.
Write-Host "Starting the program alone in an empty folder: it fetches its packs and loads every file in them..."
$t = Join-Path ([IO.Path]::GetTempPath()) "prophunt_packs_$PID"
New-Item -ItemType Directory -Force $t | Out-Null
Copy-Item $exe $t
$port = Get-Random -Minimum 7600 -Maximum 7900
$srvLog = Join-Path $t "server.log"
$srv = Start-Process $Godot -PassThru -WindowStyle Hidden -RedirectStandardOutput $srvLog -RedirectStandardError "$srvLog.err" `
    -ArgumentList "--headless --path `"$root`" -s tools/release_server.gd -- --port=$port --version=$version --dir=`"$root\builds`" --quit-after=600"
Start-Sleep -Seconds 3
$was = $env:APPDATA
$env:APPDATA = $t # (never the player's own settings)
$log = Join-Path $t "first.log"
$p = Start-Process (Join-Path $t "PropHunt.exe") -PassThru -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError "$log.err" `
    -ArgumentList "--headless -- --name=PackTest --no-lan --update-url=http://127.0.0.1:$port/latest --pack-check"
$null = $p.Handle
$env:APPDATA = $was
if (-not $p.WaitForExit(600000)) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
$out = @(Get-Content $log -ErrorAction SilentlyContinue) + @(Get-Content "$log.err" -ErrorAction SilentlyContinue)
$out | Select-String "packs:|pack check:|SCRIPT ERROR" | ForEach-Object { Write-Host $_.Line }
$good = ($out -match "packs: all here") -and -not ($out -match "SCRIPT ERROR|do not:|invalid UID") # (a UID Godot does not know: the packs' own list was not read)
foreach ($k in $packs) {
    $src = Join-Path $root $k.folder
    $want = @(Get-ChildItem $src -Recurse -Filter *.import).Count + @(Get-ChildItem $src -Recurse -Include *.tres, *.res, *.tscn).Count
    $folder = "res://" + $k.folder.Replace("\", "/")
    if (-not ($out -match [regex]::Escape("pack check: $folder $want files load"))) {
        Write-Host "  ($folder should have $want files)"
        $good = $false
    }
    $got = Join-Path $t $k.name
    if (-not (Test-Path $got) -or (Get-FileHash $got).Hash -ne (Get-FileHash (Join-Path $root "builds\$($k.name)")).Hash) { $good = $false }
}
if (-not $good) {
    Write-Host "BUILD FAILED: the program could not fetch or open its packs (logs in $t)."
    exit 1
}
Remove-Item -Recurse -Force $t -ErrorAction SilentlyContinue

if (-not $NoCopy) {
    foreach ($f in @("PropHunt.exe") + @($packs | ForEach-Object { $_.name; "$($_.name).sha256" })) {
        $from = Join-Path $root "builds\$f"
        $copy = Join-Path $Desktop $f
        Copy-Item $from $copy -Force
        if ((Get-FileHash $from).Hash -ne (Get-FileHash $copy).Hash) {
            Write-Host "BUILD FAILED: the Desktop copy of $f does not match (is the game running?)"
            exit 1
        }
    }
    Write-Host "Updated $Desktop (the program and its packs)"
}
Write-Host "BUILD OK"
exit 0
