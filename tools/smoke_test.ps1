# Network smoke test. Runs headless games with bots and checks the logs.
#   Scenario A: a listen-server host + 1 client, two short rounds (Warehouse map), MOTD + welcome chat.
#               The client also gets a generated .wav sound override (--sfx-dir) while the other
#               sounds must still use the synthesized fallback; the sound catalog is checked first.
#   Scenario B: a dedicated server + 3 clients; one client switches the map to Office
#               with the chat command "/map 2" before the first round, another chats.
#   Scenario C: Last Stand - 1 hunter vs 2 props; after one prop is found the last one is armed.
#   Scenario E: dead chat - a prop is killed with the --kill-player hook; its line must not reach the hunter.
#               The dead bot also flies the spectator free camera (--bot-freecam).
#   Scenario L: Last Stand disabled with --last-stand=0; the last prop must never get the sniper.
#   Scenario S: a 1-prop round (2 players); the lone prop is armed when the hunt clock is at 30 s.
#   Scenario LS: a frozen prop becomes the Last Stand sniper: the freeze lets go, it walks, it never auto-taunts.
#   Scenario DU: the Last Stand as a duel (1.29.0) - tools/duel_check.gd (the clock's limits, when a room is called and
#               when not, the rifle's cone); nobody can shoot in the head start, the hunters are told the room of a quiet
#               sniper, the scope makes slow; a sniped hunter gets its film, the found prop watches through the
#               sniper's eyes and an out hunter does not.
#   Scenario T: a calm 32 s hunt crosses the 30 s mark; the client must beep/log the warning;
#               the prop bot toggles freeze and must not move while frozen (--bot-freeze-toggle).
#   Scenario G: a hunter bot switches to the shotgun and fires its pellet rays.
#   Scenario M: a 1-round match ends in the MVP summary and resets the scores.
#   Scenario H: the two-storey House map builds on all peers and a round runs there (night mode on, flashlights).
#   Scenario I: the Supermarket map builds on all peers and a round runs there.
#   Scenario J: the Playground park map builds on all peers and a round runs there.
#   Scenario W: weather - the --weather=rain flag and the /weather snow chat command.
#   Scenario V: join rules - a client with another build version is refused with a clear message; on a
#               dedicated server the first player changes match settings (1.24.0: not /motd or /bots), the next
#               one takes over when they leave, anybody else needs /login (--admin-password); /bots is refused;
#               and the server goes back to its own settings when everyone has left.
#   Scenario K: the School map builds on all peers and a round runs there.
#   Scenario Q: the server snaps back a client that reports impossible position jumps (--teleport-hack),
#               refuses a burst of AK shots (--fire-hack) and a disguise taken from out of reach (--disguise-hack).
#   Scenario R: a late joiner spectates during round 1 and plays in round 2.
#   Scenario U: the host quits and the client returns to the main menu with a clear message.
#   Scenario N: LAN discovery - a client started with --discover-join finds the dedicated server's
#               UDP beacon (which carries its random game port) and joins through the list.
#   Scenario F: the Official server button - a menu client sees the server "online" through its UDP status
#               port and joins it with one press; one pointed at a dead address says "not answering" and
#               fails with the restart hint; the code's official ports match server/prophunt.service.
#   Scenario Z: lag compensation - tools/lag_comp_check.gd (rewind cap, ray vs every player shape); then a
#               hunter bot fires at a strafing prop with each shot held back 200 ms (a far server): with the
#               server's rewind (--lag-comp-assume=200) the shots hit, with --no-lag-comp they mostly miss.
#   Scenario X: taunt wheel + first-time tips + tuning - a prop bot taunts big, medium, small (+3/+2/+1,
#               3/2/1 sounds heard by the hunter) and one too early (refused); both players get their
#               team's three tips (--tips) and finish them; tools/tuning_check.gd (grenade falloff, taunt sizes).
#   Scenario P: the dedicated lobby (1.18.0) - a countdown that starts over when someone joins, "X joined"
#               / "X left" feed lines, automatic hunt time, a spawn pair 30 m+ apart, and a round voided
#               (no survival points) when its only hunter leaves; network traffic per second is logged.
#   Scenario RL: reload + out hunters + found props (1.18.0) - switching weapon mid reload keeps the AK's
#               rounds, an empty AK reloads on the trigger, a killed hunter watches only hunters (no prop
#               labels, no free camera), and with the host option on a found prop comes back as a hunter.
#   Scenario Y: a late joiner gets the decoy copies dropped before it joined; a frozen prop is still auto-taunted.
#   Scenario O: every map's room names - a name shared by rects that do not touch fails (tools/room_names.gd);
#               and every map keeps 85%+ of its props within 8 m of a look-alike (tools/lookalike_audit.gd).
#   Scenario MC: the map checker (tools/map_check.gd, 1.21.0) - no blocked doorway, prop in a wall or in the air,
#               unreachable floor, covered window or sign on any map; its self-test still catches all 11 kinds.
#   Scenario MN: the main menu in a small window (1.22.0 crashed each time it was closed from there, and every
#               other scenario is headless): its music plays, stops for a game, comes back after it, clean exit.
#   Scenario IN: infection (1.24.0) - found props turn into hunters, the last survivor gets the rifle, the play
#               of the round is filmed and shown, and everybody earns experience (--xp shows the levels).
#   Scenario MI: mischief (1.24.0) - a prop throws its voice (a second one at once is refused); once found its ghost
#               makes lamps flicker and rattles a fake prop, and every player hears it. Opens a small window.
#   Scenario PK: picking a disguise (1.26.0) - tools/pick_check.gd aims a little off at things on every map; then a
#               client walks up to nine things, uses the real wheel and key, and must become what was marked.
#   Scenario HB: bullets against every prop's real shape (tools/hit_shape_check.gd) and the grenade's flight on
#               every map (tools/grenade_check.gd), shot fakes that fall over (tools/tumble_check.gd)
#               and limp bodies (tools/ragdoll_check.gd), 1.27.0; how people walk (tools/walk_preview.gd: feet that
#               slide or stand too far apart, legs through one another, jumps, for every direction and speed), 1.29.0; every prop's
#               pieces (tools/break_check.gd: closed, the prop when put together, landed and gone in time), 1.29.0.
#   Scenario RU: the rules of 1.27.0 - a lone hunter who falls comes back once and only once, a side job and a new
#               hiding place earn points that are paid out at the end, four players get a match with even hunter turns.
#   Scenario KT: hunter tools (1.27.0) - hunters get the tool they ask for, the nearest prop answers a whistle, a
#               motion sensor notices a prop that moves next to it.
#   Scenario FF: fakes that fall over when shot or blown up (1.27.0) - they lie in the same place on every screen, also
#               for somebody who joins later, and stand where they belong in the next round.
#   Scenario KV: votes and absent players (1.27.0) - more than half of the others kick a player, who is told why and
#               not let in again; a hunter who does nothing is sent to sit out, the round is void, the next one starts without them.
#   Scenario FU: the taunt fuse and careful mode (1.29.0) - quiet props are called out one after the other, not together;
#               only the prop concerned hears of its fuse; a taunt of its own puts it out; everybody hears the last call;
#               a careful prop creeps, turns in steps that everybody sees, and a key breaks a frozen one out after a hit.
#   Scenario LB: the lobby (1.29.0) - everybody ready starts the round early, taking it back stops that, somebody away does not
#               block it; who hunts next is told before the round and then does hunt, not the same player twice; pressed on the
#               round-over screen it ends that early; another map and night at once are one build, which the players finish
#               before the server; the countdowns are 25 s before a match and 10 s between rounds and hold while the Match menu is
#               open; a press while the server still builds its map stands, and the screen says who is still loading.
#   Scenario VO: voice chat (1.24.0) - a talking prop (--voice-test=FILE is its microphone) is heard by the players
#               near it, from its place, and the sound that arrives is more than silence.
#   Scenario SK: a dedicated server whose network socket fails opens again on the same port (1.24.0); a listen
#               host in the same trouble lands in the main menu with a message that fits.
#   Scenario SF: a server that is refused some of its sends (--fail-socket) carries on, and a round is played (1.25.0).
#   Scenario GN: where people can walk on every map (tools/nav_bake.gd --check, 1.30.0): what assets/nav holds still fits the maps.
#   Scenario ST: score streaks (1.34.0): practice bots with --streak-cheap earn and call in all seven streaks in Team Deathmatch and
#     Free for All; Bomb has none.
#   Scenario GM: the shooter modes (1.30.0), bots against bots. Team Deathmatch and Free for All: kills with the guns people chose, they come
#               back, no shots at the own side count, a result; then the host goes back to prop hunt and a normal round runs. Hold the
#               Room: points, the room moves on. Bomb: a bomb is planted, rounds are won, the fight has a winner.
#   Scenario ZO: Zombies (1.30.0) - waves are beaten, points are spent, a way is opened; somebody who goes down is picked up or bleeds out,
#               the big one comes in wave 5 and the game ends when everybody is down; another player joins in the middle.
#               All six drinks with ray guns beat wave 6; a bot gives its gun to the Gun Forge and takes it back forged (1.31.0).
#   Scenario D (optional, -Only D [-Map n], default map 0): 12-bot dedicated server, two rounds, frame-time samples.
#   Scenario SB: a player's PC, then the server, freezes for 9 s over every map it loads; nobody is dropped (1.28.0).
#   Scenario UP: the menu's update button (1.28.0) against a pretend GitHub on this PC: a download that breaks off twice goes on
#      where it was and the two programs change places; a damaged one is thrown away and the old program stays.
# Usage:  powershell -ExecutionPolicy Bypass -File tools/smoke_test.ps1 [-Godot path\to\godot_console.exe] [-Only LIST, e.g. -Only A,UP,KT, out of A|B|C|E|L|S|LS|DU|T|G|M|H|I|J|W|V|K|Q|R|Y|U|N|F|Z|X|P|RL|O|MC|MN|IN|MI|PK|HB|RU|KT|FF|KV|LB|VO|SK|SF|SB|UP|GN|GM|ZO|D]
# Exit code 0 = pass. Logs: tools/smoke_logs/.
param(
    [string]$Godot = $env:GODOT,
    [string]$Only = "",
    [int]$Map = 0
)
$ErrorActionPreference = "Stop"
if (-not $Godot) { $Godot = "C:\Users\treym\OneDrive\Desktop\Tools\Godot_v4.7.2-stable_win64_console.exe" }
$root = Split-Path -Parent $PSScriptRoot
$logs = Join-Path $PSScriptRoot "smoke_logs"
New-Item -ItemType Directory -Force $logs | Out-Null
"" | Set-Content (Join-Path $logs ".gdignore")
& $Godot --headless --path $root --import *> $null

function Start-Godot([string]$name, [string[]]$gameArgs) {
    $log = Join-Path $logs "$name.log"
    # Dedicated servers count the lobby down 25 s by default (1.18.0); the scenarios keep the old quick
    # 2 s start unless they pass their own --lobby-countdown (scenario P tests the real countdown).
    if (($gameArgs -contains "--dedicated") -and -not ($gameArgs -match "^--lobby-countdown")) {
        $gameArgs = $gameArgs + @("--lobby-countdown=2")
    }
    # A lone hunter comes back once and the clock gets up to 44 s more (1.27.0). The bots shoot themselves out in a few
    # seconds and most scenarios time a short round to its end, so only scenario RU plays that rule.
    if ((($gameArgs -contains "--dedicated") -or ($gameArgs -contains "--host")) -and $name -notlike "RU_*") {
        $gameArgs = $gameArgs + @("--no-second-life")
    }
    # (1.32.0) A server plays prop hunt unless the scenario names a mode: never what this PC's own saved host settings chose
    if ((($gameArgs -contains "--dedicated") -or ($gameArgs -contains "--host")) -and -not ($gameArgs -match "^--mode=")) {
        $gameArgs = $gameArgs + @("--mode=prophunt")
    }
    # (1.31.1) Wait-All tells it to quit through this file once every check passes: see there
    Remove-Item "$log.quit" -ErrorAction SilentlyContinue
    $gameArgs = $gameArgs + @("--quit-file=$log.quit")
    $all = @("--headless", "--path", $root, "--") + $gameArgs
    $p = Start-Process -FilePath $Godot -ArgumentList $all -RedirectStandardOutput $log `
        -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    return @{ Name = $name; Proc = $p; Log = $log }
}

# Waits until every run has quit, $seconds at most for each. With $done (1.31.1): the checks that follow the wait, as a script
# block. Every 2 s they are tried on the logs so far; once ALL of them pass, the runs are told to quit (Start-Godot's --quit-file,
# main.gd), just as their --quit-after would, instead of sitting out the rest of it. The caller then runs the very same checks
# on the finished logs (". $tail"), so nothing is checked less: a scenario only stops waiting for time it did not need.
$earlyEnds = 0
$dry = $false
function Wait-All($runs, [int]$seconds, [scriptblock]$done = $null) {
    if ($done) {
        $end = (Get-Date).AddSeconds($seconds)
        while ((Get-Date) -lt $end -and @($runs | Where-Object { -not $_.Proc.HasExited }).Count -gt 0) {
            Start-Sleep -Seconds 2
            if (Test-Done $done) {
                foreach ($r in $runs) { if (-not $r.Proc.HasExited) { [IO.File]::WriteAllText("$($r.Log).quit", "") } }
                $script:earlyEnds += 1
                break
            }
        }
    }
    foreach ($r in $runs) { $r.Proc.WaitForExit($seconds * 1000) | Out-Null }
    foreach ($r in $runs) { if (-not $r.Proc.HasExited) { $r.Proc.Kill() } }
}

# True when the checks in $done would all pass on the logs as they are now (failures are not kept, nothing is printed).
function Test-Done([scriptblock]$done) {
    $was = $script:fail
    $script:fail = @()
    $script:dry = $true
    $ok = $false
    try { & $done *> $null; $ok = ($script:fail.Count -eq 0) } catch { $ok = $false }
    $script:fail = $was
    $script:dry = $false
    return $ok
}

function Read-Log($run) { return ((Get-Content $run.Log, "$($run.Log).err" -Raw) -join "`n") }

# Waits until a run's log says something (a busy PC takes its time), $seconds at most.
function Wait-Text($run, [string]$pattern, [int]$seconds) {
    $end = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $end -and (Read-Log $run) -notmatch $pattern) { Start-Sleep -Milliseconds 300 }
}

# -Only takes one scenario or a list ("A,UP,KT"): one run, so the project is imported and the sounds are checked once.
$want = @($Only.Split(",", [StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { $_.Trim().ToUpper() })
$clock = [Diagnostics.Stopwatch]::StartNew()
$times = [ordered]@{} # seconds per scenario, printed at the end (to see where the time goes)
$current = ""
function Stop-Clock {
    if ($script:current -ne "") { $script:times[$script:current] = [int]$script:clock.Elapsed.TotalSeconds; $script:current = "" }
}
function Want([string]$name) {
    if ($script:want.Count -gt 0 -and -not ($script:want -contains $name)) { return $false }
    Stop-Clock
    $script:current = $name
    $script:clock.Restart()
    return $true
}

$fail = @()
function Check([bool]$ok, [string]$what) { if (-not $ok) { $script:fail += $what } }

function Check-Rounds($run) {
    $t = Read-Log $run
    $n = $run.Name
    Check ($t -notmatch "SCRIPT ERROR|Parse Error|ERROR:") "$n log has errors"
    Check ($t -match "phase -> Hiding") "$n never saw Hiding"
    Check ($t -match "phase -> Hunting") "$n never saw Hunting"
    Check ($t -match "phase -> Round over") "$n never saw Round over"
}

function Show($runs) {
    if ($script:dry) { return }
    foreach ($r in $runs) {
        Write-Host "---- $($r.Name) ----"
        Get-Content $r.Log | Select-String "\[PH\]|ERROR" | ForEach-Object { $_.Line }
        Get-Content "$($r.Log).err" | Select-Object -First 20
    }
}

# Writes a tiny valid 16-bit mono PCM .wav for the --sfx-dir override test (never committed:
# it lives under tools/smoke_logs, which is gitignored).
function Write-TestWav([string]$Path, [double]$Freq = 440, [double]$Seconds = 0.25) {
    $rate = 22050
    $n = [int]($rate * $Seconds)
    $bytes = New-Object byte[] (44 + $n * 2)
    $enc = [System.Text.Encoding]::ASCII
    [Array]::Copy($enc.GetBytes("RIFF"), 0, $bytes, 0, 4)
    [BitConverter]::GetBytes([int](36 + $n * 2)).CopyTo($bytes, 4)
    [Array]::Copy($enc.GetBytes("WAVEfmt "), 0, $bytes, 8, 8)
    [BitConverter]::GetBytes([int]16).CopyTo($bytes, 16)
    [BitConverter]::GetBytes([int16]1).CopyTo($bytes, 20)
    [BitConverter]::GetBytes([int16]1).CopyTo($bytes, 22)
    [BitConverter]::GetBytes([int]$rate).CopyTo($bytes, 24)
    [BitConverter]::GetBytes([int]($rate * 2)).CopyTo($bytes, 28)
    [BitConverter]::GetBytes([int16]2).CopyTo($bytes, 32)
    [BitConverter]::GetBytes([int16]16).CopyTo($bytes, 34)
    [Array]::Copy($enc.GetBytes("data"), 0, $bytes, 36, 4)
    [BitConverter]::GetBytes([int]($n * 2)).CopyTo($bytes, 40)
    for ($i = 0; $i -lt $n; $i++) {
        $v = [int16]([math]::Sin(2 * [math]::PI * $Freq * $i / $rate) * 8000)
        [BitConverter]::GetBytes($v).CopyTo($bytes, 44 + $i * 2)
    }
    [System.IO.File]::WriteAllBytes($Path, $bytes)
}

# ---------------- Sound slots: every played name must be in Sfx.CATALOG (tools/sfx_list.gd)
$sfxText = (& $Godot --headless --path $root -s res://tools/sfx_list.gd -- --check 2>&1) -join "`n"
Check ($sfxText -match "sfx check: OK \(\d+ sounds") "sfx: tools/sfx_list.gd --check failed`n$sfxText"

# ---------------- Scenario A: listen server
if (Want "A") {
    $port = 24600 + (Get-Random -Maximum 200)
    # A generated test override proves file slots load; no placeholder audio is committed.
    $sfxDir = Join-Path $logs "sfx_override"
    if (Test-Path $sfxDir) { Remove-Item -Recurse -Force $sfxDir }
    New-Item -ItemType Directory -Force $sfxDir | Out-Null
    Write-TestWav (Join-Path $sfxDir "hunt_loop_1.wav") 440
    Write-TestWav (Join-Path $sfxDir "hunt_loop_2.wav") 660
    $opts = @("--port=$port", "--bot", "--map=0", "--hide-time=3", "--hunt-time=8", "--quit-after=30")
    $h = Start-Godot "A_host" (@("--host", "--name=HostBot", "--autostart=2", "--bot-chat=/laststand_off",
        "--bot-vote=2", "--low-gravity=1", "--motd=Welcome_to_Prop_Hunt") + $opts)
    Start-Sleep -Seconds 2
    $c = Start-Godot "A_client" (@("--join=127.0.0.1", "--name=ClientBot", "--bot-vote=2", "--crosshair=red,1.5",
        "--sfx-dir=$sfxDir") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($h, $c)
        Check-Rounds $h; Check-Rounds $c
        Check ((Read-Log $c) -match "connected, my id is") "A_client never connected"
        Check ((Read-Log $h) -match "Last Stand: off") "A: the /laststand off chat command did not work"
        Check ((Read-Log $h) -match "hunter look: \S+ -> hunter_t(ie|ee)") "A: no hunter character model was picked"
        Check ((Read-Log $c) -match "timer warnings - last 10 s") "A: client never got the last-10s timer warning"
        Check ((Read-Log $h) -match "voted for Office") "A: the map vote was never received"
        Check ((Read-Log $h) -match "Map vote: Office wins") "A: the Office map did not win the vote"
        Check ((Read-Log $h) -match "built map Office") "A: the vote did not switch the map"
        Check ((Read-Log $h) -match "built map Office \((6[5-9][0-9]|7[0-9][0-9]|8[0-4][0-9]|850) decoys\)") "A: Office decoy density is outside 650-850"
        Check ((Read-Log $h) -match "low gravity on") "A: the --low-gravity flag was not applied"
        Check ((Read-Log $h) -match "round jingle") "A: no win/lose jingle at round end"
        Check ((Read-Log $h) -match "music -> lobby_loop") "A: the lobby music never started"
        Check ((Read-Log $h) -match "room ->") "A: the HUD room label was never computed"
        Check ((Read-Log $h) -match "built map Warehouse Block \((6[0-9][0-9]|7[0-9][0-9]|800) decoys\)") "A: Warehouse Block decoy density is outside 600-800"
        Check ((Read-Log $h) -match "badge: Round MVP") "A: the recap badges were not printed"
        Check ((Read-Log $h) -match "badge: Round MVP: \S+ with \d+ points? this round") "A: the Round MVP is not from this round's points"
        Check ((Read-Log $c) -match "round awards:") "A: the client never got the end-of-round awards"
        Check ((Read-Log $c) -match "hiding spots revealed") "A: the client never got the end-of-round hiding-spot reveal"
        Check ((Read-Log $c) -match "crosshair preset: red 1.50x") "A: the --crosshair test arg was not applied"
        Check ((Read-Log $c) -match "crosshair: red 1.50x") "A: the HUD never applied the crosshair preset"
        Check (((Read-Log $h) + (Read-Log $c)) -match "intro \(prop\)") "A: no prop round-intro card"
        Check ((Read-Log $h) -match "MOTD: Welcome to Prop Hunt") "A: the --motd flag was not applied"
        Check ((Read-Log $c) -match "MOTD: Welcome to Prop Hunt") "A: the client never received the MOTD"
        Check ((Read-Log $c) -match "Welcome! Welcome to Prop Hunt") "A: the client never got the MOTD welcome chat"
        Check ((Read-Log $c) -match "new-player hint shown") "A: the lobby new-player hint never showed"
        Check ((Read-Log $c) -match "sfx file: hunt_loop <- .*hunt_loop_\d\.wav") "A: the --sfx-dir test override was never loaded"
        Check ((Read-Log $c) -match "sfx synth: lobby_loop") "A: the synthesized sound fallback stopped working"
        Check ((Read-Log $h) -match "sfx file: lobby_loop <- res://assets/sfx/lobby_loop\.ogg") "A: the committed ElevenLabs music file was not used"
        Check ((Read-Log $h) -match "sfx file: (step|scrape) <- res://assets/sfx/(step|scrape)_\d\.ogg") "A: the committed ElevenLabs footstep variations were not used"
        Check ((Read-Log $h) -match "announcer: vo_hide") "A: no announcer line when hiding started"
        Check ((Read-Log $h) -match "announcer: vo_hunt") "A: no announcer line when the hunt started"
        Check ((Read-Log $h) -match "announcer: vo_(hunters|props)_win") "A: no announcer winner line"
    }
    Wait-All @($h, $c) 60 $tail
    . $tail
}

# ---------------- Scenario E: dead chat stays with the dead
if (Want "E") {
    $port = 24400 + (Get-Random -Maximum 200)
    $opts = @("--port=$port", "--bot", "--hide-time=3", "--hunt-time=20", "--last-stand=0", "--quit-after=18")
    $h = Start-Godot "E_host" (@("--host", "--name=HostBot", "--autostart=2", "--first-hunter=HostBot",
        "--kill-player=ClientBot") + $opts)
    Start-Sleep -Seconds 2
    $c = Start-Godot "E_client" (@("--join=127.0.0.1", "--name=ClientBot", "--dead-chat=deadsecret",
        "--bot-freecam", "--quit-on-disconnect") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($h, $c)
        Check-Rounds $h; Check-Rounds $c
        Check ((Read-Log $h) -match "test hook: killed ClientBot") "E: the kill test hook never fired"
        Check ((Read-Log $h) -match "DEAD chat from ClientBot") "E: the server never saw the dead chat"
        Check ((Read-Log $h) -cnotmatch "deadsecret") "E: dead chat leaked to the living hunter"
        Check ((Read-Log $c) -match "\[DEAD\].*deadsecret") "E: the dead prop never saw its own dead chat"
        Check ((Read-Log $c) -match "free cam on") "E: the dead prop never toggled the free camera"
        Check ((Read-Log $c) -match "free cam flew \d+\.\d m at \d+ m/s \(fast\)") "E: the free camera never flew fast"
        Check ((Read-Log $c) -match "free cam reset \(respawn\)") "E: the free camera did not reset on respawn"
    }
    Wait-All @($h, $c) 30 $tail
    . $tail
}

# ---------------- Scenario B: dedicated server + 3 clients, map switch by chat command
if (Want "B") {
    $port = 24800 + (Get-Random -Maximum 200)
    $opts = @("--port=$port", "--quit-after=32")
    # Last Stand off: with 1 prop the solo arming would extend this short test round past quit-after.
    $s = Start-Godot "B_server" (@("--dedicated", "--name=Server", "--autostart=3", "--hide-time=3", "--hunt-time=10",
        "--ratio=2", "--last-stand=0", "--admin-password=smokeB") + $opts)
    Start-Sleep -Seconds 2
    $c1 = Start-Godot "B_client1" (@("--join=127.0.0.1", "--name=Bot", "--bot", "--login=smokeB", "--bot-chat=/map_2") + $opts)
    $c2 = Start-Godot "B_client2" (@("--join=127.0.0.1", "--name=Bot", "--bot", "--bot-chat=hello_everyone") + $opts)
    $c3 = Start-Godot "B_client3" (@("--join=127.0.0.1", "--name=Bot", "--bot") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "dedicated server") "B_server did not start as dedicated"
        Check ($st -match "built map Office") "B_server never switched to the Office map"
        Check ((Read-Log $c3) -match "built map Office") "B_client3 never switched to the Office map"
        Check ((Read-Log $c3) -match "chat <Bot\d?> hello everyone") "B_client3 never got the chat message"
        Check ($st -match "Bot2 joined" -and $st -match "Bot3 joined") "duplicate names were not made unique"
        Check ($st -match "Bot\d? is now an admin") "B: the client's /login with the admin password failed"
    }
    Wait-All @($s, $c1, $c2, $c3) 70 $tail
    . $tail
}

# ---------------- Scenario C: Last Stand - 1 hunter vs 2 props; when one prop is found the last gets a sniper
if (Want "C") {
    $port = 25000 + (Get-Random -Maximum 200)
    $s = Start-Godot "C_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--hide-time=3", "--hunt-time=35", "--first-hunter=Hunter", "--quit-after-rounds=1", "--quit-after=115",
        "--spawn-pair=0") # the map's main pair: the test bot must reach a prop in time (P covers the pairs)
    Start-Sleep -Seconds 2
    # The round can run up to hide + hunt + the head start + LAST_STAND_MIN_TIME; the server quits 3 s after it ends,
    # and the clients quit when the server goes away.
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--bot-zoom", "--quit-on-disconnect", "--quit-after=125")
    $c1 = Start-Godot "C_hunter" (@("--name=Hunter", "--bot-scan", "--bot-grenade", "--bot-reload", "--reload-swap", "--bot-spray") + $opts)
    $c2 = Start-Godot "C_propA" (@("--name=PropA", "--bot-clone") + $opts)
    $c3 = Start-Godot "C_propB" (@("--name=PropB", "--disguise-hack") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "quitting after 1 round") "C: round 1 never finished"
        Check ($st -match "1 hunter vs 2 props") "C: round was not 1 hunter vs 2 props"
        Check ($st -match "LAST STAND: Prop. is armed") "C: the last prop never got the sniper (Last Stand)"
        Check ((Read-Log $c1) -match "LAST STAND!") "C: clients never heard about the Last Stand"
        Check ((Read-Log $c1) -match "Prop.: Last Stand character") "C: the armed prop never turned into the Last Stand character"
        Check ($st -match "LAST STAND: Prop. is armed \(rifle 5/5\)") "C: the rifle did not start with 5 rounds"
        Check ($st -match "LAST STAND: Prop. is armed \(rifle 5/5\), 100/100 hp") "C: the armed prop did not get 100 health"
        Check ($st -match "sniper shot 1/5") "C: the armed bot never fired the rifle"
        Check ((Read-Log $c1) -match "sniper revealed by the shot") "C: the hunter never got the sniper reveal marker"
        Check ($st -match "used the scanner") "C: the hunter bot never used the scanner"
        Check ((Read-Log $c1) -match "scanner result:") "C: the hunter never got a scanner result"
        Check ($st -match "threw a grenade") "C: the hunter bot never threw a grenade"
        Check ($st -match "grenade exploded") "C: the thrown grenade never exploded"
        Check ($st -match "reloading the AK") "C: the hunter bot never reloaded the AK"
        Check ($st -match "reloaded the AK") "C: the AK reload never completed"
        Check ($st -match "dropped a decoy clone") "C: the prop bot never dropped a decoy clone"
        Check ($st -match "got a speed burst") "C: a hit prop never got its speed burst"
        Check ($st -match "hit puff") "C: hunter hits never left a puff"
        Check ($st -match "decoy sprayed") "C: no decoy was ever spray-marked"
        Check ($st -match "kill cam for Prop") "C: no dead prop got a kill cam"
        Check ($st -match "Hunter: shot refused \(reloading\)") "C: the shotgun fired during an AK reload"
        Check ($st -match "refused PropB's disguise as a .+: no .+ in reach") "C: the server accepted a remote prop's disguise from out of reach"
        Check ((Read-Log $c3) -match "PropB: disguise refused") "C: the remote prop was not told its disguise was refused"
        $clients = ((Read-Log $c1) + (Read-Log $c2) + (Read-Log $c3))
        Check ($clients -notmatch "feed: \[grenade\] .+ grenade hit ") "C: a non-lethal grenade hit was announced in the feed"
        if ($st -match "used the scanner: \d+ use\(s\) left, [1-9]") {
            Check ($clients -match "Prop[AB]: scanned by a hunter") "C: a scanned prop was not warned"
        }
        Check ($clients -match "spray tag on a decoy") "C: a hunter client never got the spray tag"
        Check ($clients -match "kill cam \(killed by") "C: no client applied the kill cam"
        Check ($clients -match "spectator label:") "C: spectators never got name/disguise labels"
        Check ($clients -match "hit knockback") "C: a hit prop never got its knockback"
        Check ($clients -match "damage direction marker") "C: a hit prop never got the damage direction marker"
        Check ($clients -match "death screen .*with the") "C: the death screen never got the killer weapon"
        Check ($clients -match "feed: \[(AK|shotgun|grenade)\]") "C: no weapon prefix in the kill feed"
        Check ($clients -match "health tag") "C: no health tag after a prop hit"
        Check ($clients -match "heartbeat on") "C: the sniper scope never triggered a heartbeat"
        Check ($clients -match "steady aim \(scope sway suppressed\)") "C: scoped bot never used steady aim (scope sway)"
        Check ($clients -match "Last Stand music starts") "C: Last Stand music never started"
        Check ($clients -match "Last Stand music stops") "C: Last Stand music never stopped at round end"
        Check ($clients -match "music -> hunt_loop") "C: the hunting music never started"
        Check ($st -match "Last Stand: Prop\w* (sniped [1-9]\d* hunters?|held out for \d+ seconds?)") "C: missing the Last Stand recap line"
    }
    Wait-All @($s, $c1, $c2, $c3) 130 $tail
    . $tail
}

# ---------------- Scenario L: Last Stand disabled by the host flag
if (Want "L") {
    $port = 25200 + (Get-Random -Maximum 200)
    $s = Start-Godot "L_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--hide-time=3", "--hunt-time=35", "--first-hunter=Hunter", "--last-stand=0", "--auto-taunt=6",
        "--quit-after-rounds=1", "--quit-after=70", "--spawn-pair=0") # main pair, as in C
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--bot-zoom", "--quit-on-disconnect", "--quit-after=80")
    # --bot-seek: the hunter walks the navmesh to a prop and holds fire until it is in view, so it
    # finds one in the 35 s hunt instead of spraying fakes through walls until the penalty drops it
    $c1 = Start-Godot "L_hunter" (@("--name=Hunter", "--bot-seek") + $opts)
    $c2 = Start-Godot "L_propA" (@("--name=PropA") + $opts)
    $c3 = Start-Godot "L_propB" (@("--name=PropB") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "last stand off") "L: the --last-stand=0 flag was not applied"
        Check ($st -match "1 hunter vs 2 props") "L: round was not 1 hunter vs 2 props"
        Check ($st -match "Hunter found Prop") "L: the hunter never found a prop (cannot verify the disabled Last Stand)"
        Check ($st -cnotmatch "LAST STAND") "L: Last Stand happened even though it was disabled"
        Check ($st -cnotmatch "sniper") "L: a sniper rifle appeared even though Last Stand was disabled"
        Check ($st -notmatch "(?s)phase -> Hiding(?:(?!phase -> Hunting).)*taunted \(\+1\)") "L: a taunt during hiding scored a point"
    }
    Wait-All @($s, $c1, $c2, $c3) 85 $tail
    . $tail
}

# ---------------- Scenario S: solo prop Last Stand (2 players, hunt clock starts below 30 s)
if (Want "S") {
    $port = 25400 + (Get-Random -Maximum 200)
    $s = Start-Godot "S_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=2", "--ratio=2",
        "--hide-time=3", "--hunt-time=5", "--first-hunter=Hunter", "--quit-after-rounds=1", "--quit-after=75")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--bot-zoom", "--quit-on-disconnect", "--quit-after=80")
    $c1 = Start-Godot "S_hunter" (@("--name=Hunter", "--hide-hud") + $opts)
    $c2 = Start-Godot "S_prop" (@("--name=Prop", "--armed-hack") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2)
        foreach ($r in @($s, $c1, $c2)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "1 hunter vs 1 prop\b") "S: round was not 1 hunter vs 1 prop"
        Check ($st -match "SOLO LAST STAND: Prop is armed \(rifle 5/5\)") "S: the lone prop never got the sniper at 30 s"
        Check ((Read-Log $c1) -match "Hunter: blindfold stays up with the HUD hidden") "S: hiding the HUD (F1) lifted the hunter's blindfold"
        Check ($st -match "SOLO LAST STAND: Prop is armed \(rifle 5/5\), 100/100 hp") "S: the armed prop did not get 100 health"
        Check ($st -match "refused Prop's disguise as a .+: the Last Stand sniper has no disguise") "S: the armed sniper could change disguise"
        Check ($st -match "clone refused for Prop: the Last Stand sniper") "S: the armed sniper could drop a decoy clone"
        if ($st -match "sniper shot 5/5") {
            Check ($st -match "Prop is out of rifle rounds - a prop again as a .+ \(\d+/\d+ hp\)") "S: the empty sniper stayed armed"
        }
        Check (((Read-Log $c1) + (Read-Log $c2)) -notmatch "\[sniper\] \S+ \(the ") "S: the sniper kill feed named its disguise"
    }
    Wait-All @($s, $c1, $c2) 85 $tail
    . $tail
}

# ---------------- Scenario LS: the Last Stand sniper is a person, not a prop (frozen when it is armed, then quiet)
if (Want "LS") {
    $port = 25500 + (Get-Random -Maximum 90)
    $s = Start-Godot "LS_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=2", "--ratio=2", "--auto-taunt=3",
        "--hide-time=3", "--hunt-time=40", "--first-hunter=Hunter", "--quit-after=45")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--bot-hold-fire", "--no-taunt", "--quit-on-disconnect", "--quit-after=50")
    $c1 = Start-Godot "LS_hunter" (@("--name=Hunter") + $opts)
    $c2 = Start-Godot "LS_prop" (@("--name=Prop", "--bot-freeze", "--armed-walk-test") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2)
        $st = Read-Log $s
        $pt = Read-Log $c2
        foreach ($r in @($s, $c1, $c2)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR") "LS: $($r.Name) had script errors" }
        $at = $st.IndexOf("SOLO LAST STAND: Prop is armed")
        Check ($at -gt 0) "LS: the lone prop was never armed"
        if ($at -gt 0) {
            Check ($st.Substring(0, $at) -match "Prop auto-taunted \(frozen\)") "LS: the frozen prop did not auto-taunt before it was armed"
            Check ($st.Substring($at) -notmatch "Prop auto-taunted") "LS: the armed sniper still auto-taunted"
        }
        Check ($pt -match "Prop: freeze off \(armed\)") "LS: arming a frozen prop did not let go of it"
        $m = [regex]::Match($pt, "armed walk test: ([\d.]+) m in 3 s, freeze (\w+)")
        Check ($m.Success -and $m.Groups[2].Value -eq "off" -and [double]$m.Groups[1].Value -ge 2.0) "LS: the new sniper could not walk away ($($m.Value))"
    }
    Wait-All @($s, $c1, $c2) 60 $tail
    . $tail
}

# ---------------- Scenario DU: the Last Stand as a duel (1.29.0)
if (Want "DU") {
    $log = Join-Path $logs "DU_sums.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/duel_check.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(90000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    Check ((Read-Log @{ Log = $log }) -match "duel check: OK") "DU: the rules of the duel are wrong (see DU_sums.log)"
    # a quiet duel: the head start, the clock, the room call, walking with the eye at the scope
    # (the hunter fires all the time and now and then meets Ada at once; then the duel is over before any call is due, or a hit shoves Ada while its walk is timed: it is played again)
    foreach ($try in 1..5) {
        $port = 31600 + (Get-Random -Maximum 90)
        $s = Start-Godot "DU_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=1", "--autostart=3", "--ratio=3",
            "--hide-time=4", "--hunt-time=60", "--first-hunter=Hunter", "--duel=3,3,20,20", "--duel-last=Ada", "--call-quiet=4", "--quit-after=40")
        Start-Sleep -Seconds 2
        $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--quit-on-disconnect", "--quit-after=45")
        $h = Start-Godot "DU_hunter" (@("--name=Hunter", "--early-hack") + $opts)
        $a = Start-Godot "DU_ada" (@("--name=Ada", "--bot-hold-fire", "--bot-zoom", "--armed-walk-test") + $opts)
        # (Pat has a small window: what one sees through the sniper's eyes, and after the camera key, is only there with a picture)
        $log = Join-Path $logs "DU_pat.log"
        $p = Start-Process -FilePath $Godot -ArgumentList (@("--path", $root, "--resolution", "640x360", "--position", "40,40", "--audio-driver", "Dummy", "--",
            "--name=Pat", "--bot-freeze", "--bot-view", "--graphics=low") + $opts) -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
        $b = @{ Name = "DU_pat"; Proc = $p; Log = $log }
        Wait-All @($s, $h, $a, $b) 50
        Show @($s, $h, $a, $b)
        $st = Read-Log $s
        $m = [regex]::Match($st, "duel: over after ([\d.]+) s")
        $shoved = (Read-Log $a) -match "Ada: (hit knockback|speed burst)" # (a hit pushes the prop, and it bursts away: no walk to time)
        if ((-not $m.Success -or [double]$m.Groups[1].Value -ge 6.0) -and -not $shoved) { break }
        foreach ($r in @($s, $h, $a, $b)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "DU: $($r.Name) had script errors" }
        if ($try -lt 5) { Write-Host "DU: the quiet duel was over after $($m.Groups[1].Value) s or Ada was hit (shoved $shoved), once more" }
    }
    $begin = $st.IndexOf("s head start for Ada, then 60 s on the clock")
    $fight = $st.IndexOf("last stand: the head start is over")
    Check ($begin -gt 0) "DU: no head start, or the clock was not raised to 60 s"
    Check ($fight -gt $begin) "DU: the head start never ended"
    if ($begin -gt 0 -and $fight -gt $begin) {
        $early = $st.Substring($begin, $fight - $begin)
        Check ($early -match "Hunter: shot refused \(head start\)") "DU: the server was not asked for a shot in the head start (nothing tested)"
        Check ($early -notmatch "hit puff|sniper shot|threw a grenade|grenade exploded|decoy sprayed|found Ada") "DU: somebody could shoot in the head start"
    }
    Check ((Read-Log $h) -match "Hunter: guns are down") "DU: the hunter was not told why its gun stays down"
    Check ((Read-Log $h) -match "Hunter: told: the sniper is in the \w+") "DU: the hunters were never told the room"
    Check ((Read-Log $a) -match "Ada: the hunters were told my room") "DU: the sniper does not know that they were told"
    $m = [regex]::Match((Read-Log $a), "armed walk test: .+ ([\d.]+) m/s at most through the scope")
    Check ($m.Success -and [double]$m.Groups[1].Value -le 3.6) "DU: the sniper runs with the eye at the scope ($($m.Value))" # half of 6 m/s, 1.15 times in the head start
    Check ((Read-Log $b) -match "Pat: in the sniper's eyes: its body in the picture false") "DU: the found prop did not look through the sniper's eyes in a real picture"
    Check ((Read-Log $b) -match "Pat: after the camera key: its body in the picture true, its rifle in front of us false") "DU: after the camera key the sniper is gone or its rifle still hangs in the picture"
    foreach ($r in @($s, $h, $a, $b)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "DU: $($r.Name) had script errors" }
    # a shot that hits: the film for the hunter, and who may look through the sniper's eyes
    # (it films the first hunter for 2.5 s; when the sniper gets the other one within that time, the round is over before anybody watches, and it is played again)
    foreach ($try in 1..5) {
        $port = 31700 + (Get-Random -Maximum 90)
        $s = Start-Godot "DU_server2" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=1", "--autostart=4", "--ratio=2",
            "--hide-time=8", "--hunt-time=90", "--first-hunter=Gus", "--duel=3,3,20,20", "--duel-last=Ada", "--duel-face=9", "--quit-after-rounds=1", "--quit-after=110")
        Start-Sleep -Seconds 2
        $opts = @("--join=127.0.0.1", "--port=$port", "--no-taunt", "--quit-on-disconnect", "--quit-after=115")
        $a = Start-Godot "DU_sniper" (@("--name=Ada", "--practice-bot", "--bot-skill=2") + $opts)
        $cl = @()
        foreach ($n in @("Gus", "Hal", "Pat")) { $cl += Start-Godot "DU_$n" (@("--name=$n", "--bot", "--bot-hold-fire", "--bot-freecam") + $opts) }
        Wait-Text $s "Ada sniped (Gus|Hal|Pat)!" 100
        $hit = Get-Date
        Wait-Text $s "duel: over after" 80
        $between = ((Get-Date) - $hit).TotalSeconds
        Wait-All (@($s, $a) + $cl) 60
        Show (@($s, $a) + $cl)
        $st = Read-Log $s
        if ($between -ge 3.2) { break }
        $m = [regex]::Match($st, "Ada sniped (Gus|Hal|Pat)!")
        foreach ($c in $cl) {
            if ($m.Success -and $c.Name -eq "DU_$($m.Groups[1].Value)") { Check ((Read-Log $c) -notmatch "watching through the sniper's eyes|free cam on") "DU: $($c.Name), an out hunter, looked through the sniper's eyes or flew around" }
        }
        foreach ($r in (@($s, $a) + $cl)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "DU: $($r.Name) had script errors" }
        if ($try -lt 5) { Write-Host ("DU: both hunters were out within {0:n1} s, once more" -f $between) }
    }
    $m = [regex]::Match($st, "Ada sniped (Gus|Hal|Pat)!")
    Check $m.Success "DU: the practice bot never hit a hunter that stood in front of it"
    Check ($st -match "Ada: sniper shot 1/5") "DU: the practice bot never fired the rifle"
    $watched = 0
    foreach ($c in $cl) {
        $t = Read-Log $c
        $who = $c.Name.Substring(3)
        if ($m.Success -and $who -eq $m.Groups[1].Value) {
            Check ($t -match "$who`: sniped film \(by Ada, \d+ m\)") "DU: $who was sniped and saw no film of it"
            Check ($t -notmatch "watching through the sniper's eyes|free cam on") "DU: $who, an out hunter, looked through the sniper's eyes or flew around"
            Check ($t -match "$who`: out hunter - watching hunters only") "DU: $who, an out hunter, may watch anybody"
            Check ($t -match "$who`: free cam refused \(out hunter\)") "DU: $who, an out hunter, was not refused the free camera"
        }
        if ($t -match "$who`: watching through the sniper's eyes \(Ada\)") { $watched++ }
    }
    Check ($watched -eq 1) "DU: $watched player(s) watched through the sniper's eyes, not just the one found prop"
    Check ($st -match "duel: over after [\d.]+ s .+ winner (Prop|Hunter)") "DU: the duel had no proper end"
    Check ((Read-Log $a) -match "Ada: the duel ends: (You got away!|Last one standing!|Sniper down!) ") "DU: the sniper was not told how the duel ended"
    foreach ($c in $cl) { Check ((Read-Log $c) -match "the duel ends: (The sniper got away!|Last one standing!|Sniper down!) ") "DU: $($c.Name) was not told how the duel ended" }
    Check ((($cl | ForEach-Object { Read-Log $_ }) -join "") -match "the Last Stand title waited for my film") "DU: the prop found last had the title over its own film"
    foreach ($r in (@($s, $a) + $cl)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "DU: $($r.Name) had script errors" }
}

# ---------------- Scenario T: timer warnings (calm hunt, no hunters, crosses 30 s)
if (Want "T") {
    $port = 25600 + (Get-Random -Maximum 200)
    $s = Start-Godot "T_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=1", "--allow-solo",
        "--hide-time=2", "--hunt-time=32", "--quit-after=12")
    Start-Sleep -Seconds 2
    $c1 = Start-Godot "T_client" @("--join=127.0.0.1", "--port=$port", "--name=Loner", "--bot", "--bot-sprint", "--unstuck-wall-test",
        "--bot-freeze-toggle", "--bot-jump", "--quit-on-disconnect", "--quit-after=15")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1)
        Check ((Read-Log $c1) -match "phase -> Hunting") "T: the client never saw the hunt start"
        Check ((Read-Log $c1) -match "round timer at 30 s") "T: the client never got the 30 s timer warning"
        Check ((Read-Log $c1) -match "Loner: jumped 1\.(0[89]|1[0-2]) m high") "T: a jump is not as high as PH.JUMP_HEIGHT (1.1 m)"
        Check ((Read-Log $c1) -match "Loner: freeze on") "T: the prop never toggled freeze on"
        Check ((Read-Log $c1) -match "frozen 3 s, moved 0\.0\d m") "T: a frozen prop still moved"
        Check ((Read-Log $c1) -match "Loner: freeze off") "T: the prop never toggled freeze off"
        Check ((Read-Log $c1) -match "Loner: stamina empty") "T: a sprinting prop never ran out of stamina"
        Check ((Read-Log $c1) -match "Loner: unstuck wall test \(.+\): stays on this side") "T: the unstuck spot search went through a wall"
    }
    Wait-All @($s, $c1) 20 $tail
    . $tail
}

# ---------------- Scenario G: shotgun pellet rays
if (Want "G") {
    $port = 26200 + (Get-Random -Maximum 200)
    $s = Start-Godot "G_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--last-stand=0", "--hide-time=3", "--hunt-time=15", "--first-hunter=Hunter",
        "--quit-after-rounds=1", "--quit-after=30")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=35")
    $c1 = Start-Godot "G_hunter" (@("--name=Hunter", "--bot-shotgun", "--bot-sprint", "--bot-crouch") + $opts)
    $c2 = Start-Godot "G_propA" (@("--name=PropA") + $opts)
    $c3 = Start-Godot "G_propB" (@("--name=PropB") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "1 hunter vs 2 props") "G: round was not 1 hunter vs 2 props"
        Check ($st -match "fired the shotgun") "G: the hunter bot never fired the shotgun"
        Check ($st -notmatch "fired the shotgun \([1-9]\d* prop\(s\) hit, \d+ fake pellet\(s\), penalty [1-9]") "G: a shotgun blast that hit a real prop still charged the fake-prop penalty"
        Check ((Read-Log $c1) -match "stamina empty") "G: the sprinting hunter never ran out of stamina"
        Check ((Read-Log $c1) -match "crouched") "G: the hunter bot never crouched"
        Check (((Read-Log $c2) + (Read-Log $c3)) -match "Hunter is seen holding the shotgun") "G: props never saw the hunter's shotgun (remote hunters always showed the AK)"
        Check ((Read-Log $c1) -match "Hunter: HUD props left: \d+") "G: the hunter's HUD never showed how many props are left"
    }
    Wait-All @($s, $c1, $c2, $c3) 40 $tail
    . $tail
}

# ---------------- Scenario M: match summary + score reset (a 1-round match)
if (Want "M") {
    $port = 27000 + (Get-Random -Maximum 200)
    $opts = @("--port=$port", "--bot", "--map=0", "--rounds=1", "--hide-time=3", "--hunt-time=6",
        "--last-stand=0", "--quit-after=30")
    $h = Start-Godot "M_host" (@("--host", "--name=HostBot", "--autostart=2", "--first-hunter=HostBot") + $opts)
    Start-Sleep -Seconds 2
    $c = Start-Godot "M_client" (@("--join=127.0.0.1", "--name=ClientBot", "--quit-on-disconnect") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($h, $c)
        $st = Read-Log $h
        Check ($st -match "phase -> Hiding" -and $st -match "phase -> Hunting") "M: the round never ran"
        Check ($st -match "phase -> Match over") "M: no match summary phase"
        Check ($st -match "MATCH MVP:") "M: no MVP line"
        Check ($st -match "Most taunts:") "M: no most-taunts line"
        Check ($st -match "Most finds:") "M: no most-finds line"
        Check ($st -match "Longest survivor:") "M: no longest-survivor line"
        Check ($st -match "Most fake props shot:") "M: no most-fake-props line"
        Check ($st -match "scores reset") "M: the scores were never reset after the summary"
        Check ($st -match "scores reset, hunter turns reset") "M: the hunter rotation was not reset with the match"
        Check ((Read-Log $c) -match "phase -> Match over") "M: the client missed the match summary"
    }
    Wait-All @($h, $c) 40 $tail
    . $tail
}

# ---------------- Scenario H: two-storey House map
if (Want "H") {
    $port = 27200 + (Get-Random -Maximum 200)
    $s = Start-Godot "H_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--map=2", "--hide-time=3", "--hunt-time=10", "--last-stand=0", "--first-hunter=Hunter", "--night=1",
        "--quit-after=30")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=35")
    $c1 = Start-Godot "H_hunter" (@("--name=Hunter", "--bot-flashlight") + $opts)
    $c2 = Start-Godot "H_propA" (@("--name=PropA") + $opts)
    $c3 = Start-Godot "H_propB" (@("--name=PropB") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "built map House") "H: the server never built the House map"
        # 1.15.0 polish: the lawns gained ten activity zones and the twin pass gives lone props a
        # look-alike (704 -> 800 decoys), a deliberate density change, so the band moved up with it.
        Check ($st -match "built map House \((7[0-9][0-9]|8[0-7][0-9]|880) decoys") "H: House decoy density is outside 700-880"
        Check ((Read-Log $c1) -match "built map House") "H: the client never built the House map"
        Check ($st -match "1 hunter vs 2 props") "H: round was not 1 hunter vs 2 props"
        Check ($st -match "night on") "H: the --night=1 flag was not applied"
        Check ((Read-Log $c1) -match "decoys, night") "H: the client never built the House map at night"
        Check ((Read-Log $c1) -match "flashlight on") "H: the night hunter never got a flashlight"
        Check ((Read-Log $c1) -match "flashlight empty") "H: the night flashlight battery never ran out"
        Check ($st -match "flashlight beam off") "H: the other peers never saw the flashlight turn off"
    }
    Wait-All @($s, $c1, $c2, $c3) 40 $tail
    . $tail
}

# ---------------- Scenario I: Supermarket map
if (Want "I") {
    $port = 27400 + (Get-Random -Maximum 200)
    $s = Start-Godot "I_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--map=3", "--hide-time=3", "--hunt-time=10", "--last-stand=0", "--first-hunter=Hunter",
        "--quit-after=30")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=35")
    $c1 = Start-Godot "I_hunter" (@("--name=Hunter") + $opts)
    $c2 = Start-Godot "I_propA" (@("--name=PropA") + $opts)
    $c3 = Start-Godot "I_propB" (@("--name=PropB") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "built map Supermarket") "I: the server never built the Supermarket map"
        Check ((Read-Log $c1) -match "built map Supermarket") "I: the client never built the Supermarket map"
        Check ($st -match "built map Supermarket \((4[2-9][0-9]|5[0-9][0-9]|600) decoys\)") "I: Supermarket decoy density is outside 420-600"
        Check ((Read-Log $c1) -match "built map Supermarket \((4[2-9][0-9]|5[0-9][0-9]|600) decoys\)") "I: a client's Supermarket decoy density is outside 420-600"
        Check ($st -match "shelf stock: (3[0-9][0-9]|[4-9][0-9][0-9]|[1-9][0-9]{3,}) look-alike goods") "I: the Supermarket shelves are not stocked on the server"
        Check ((Read-Log $c1) -match "shelf stock: (3[0-9][0-9]|[4-9][0-9][0-9]|[1-9][0-9]{3,}) look-alike goods") "I: the Supermarket shelves are not stocked on a client"
        Check ($st -match "1 hunter vs 2 props") "I: round was not 1 hunter vs 2 props"
    }
    Wait-All @($s, $c1, $c2, $c3) 40 $tail
    . $tail
}

# ---------------- Scenario J: Playground park map
if (Want "J") {
    $port = 27600 + (Get-Random -Maximum 200)
    $s = Start-Godot "J_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--map=4", "--hide-time=3", "--hunt-time=10", "--last-stand=0", "--first-hunter=Hunter",
        "--quit-after=30")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=35")
    $c1 = Start-Godot "J_hunter" (@("--name=Hunter") + $opts)
    $c2 = Start-Godot "J_propA" (@("--name=PropA") + $opts)
    $c3 = Start-Godot "J_propB" (@("--name=PropB") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "built map Playground") "J: the server never built the Playground map"
        # 1.15.0 polish: entrance and picnic groups plus the twin pass (384 -> 436 decoys); band moved up.
        Check ($st -match "built map Playground \((3[8-9][0-9]|4[0-9][0-9]|500) decoys\)") "J: Playground decoy density is outside 380-500"
        Check ((Read-Log $c1) -match "built map Playground") "J: the client never built the Playground map"
        Check ($st -match "1 hunter vs 2 props") "J: round was not 1 hunter vs 2 props"
    }
    Wait-All @($s, $c1, $c2, $c3) 40 $tail
    . $tail
}

# ---------------- Scenario W: weather - rain from the CLI, then snow via the chat command
if (Want "W") {
    $port = 28000 + (Get-Random -Maximum 200)
    $s = Start-Godot "W_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--map=4", "--hide-time=3", "--hunt-time=10", "--last-stand=0", "--first-hunter=Hunter",
        "--weather=rain", "--admin-password=smokeW", "--quit-after=38")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=43")
    $c2 = Start-Godot "W_propA" (@("--name=PropA") + $opts)
    $c3 = Start-Godot "W_propB" (@("--name=PropB") + $opts)
    # The hunter turns the rain into snow as soon as it is in: it comes once PropA has built its map and has its rain.
    for ($i = 0; $i -lt 40 -and (Read-Log $c2) -notmatch "weather: rain"; $i++) { Start-Sleep -Milliseconds 500 }
    $c1 = Start-Godot "W_hunter" (@("--name=Hunter", "--login=smokeW", "--bot-chat=/weather_snow") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "built map Playground") "W: the server never built the Playground map"
        Check ($st -match "weather rain") "W: the --weather=rain flag was not applied"
        Check ((Read-Log $c2) -match "weather: rain, \d+ particles, rain sound") "W: a client never got the rain view + sound"
        Check ($st -match "Weather: snow") "W: the /weather snow chat command did not work"
        Check ($st -match "Hunter is now an admin") "W: the hunter's /login with the admin password failed"
        Check ((Read-Log $c1) -match "weather: snow") "W: the client never switched to snow live"
        Check ((Read-Log $c2) -match "weather roof map on") "W: rain had no roof collision (it would fall indoors)"
        Check ((Read-Log $c1) -match "weather: snow, \d+ particles, snow sound") "W: the client's snow view had no wind sound"
    }
    Wait-All @($s, $c1, $c2, $c3) 48 $tail
    . $tail
}

# ---------------- Scenario V: join rules - build version check, admin-only commands, /bots off
if (Want "V") {
    $port = 28400 + (Get-Random -Maximum 200)
    $s = Start-Godot "V_server" @("--dedicated", "--name=Server", "--port=$port", "--admin-password=vpass",
        "--quit-after=30")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect")
    $first = Start-Godot "V_first" (@("--name=First", "--bot-chat=/night_on|/rounds_3|/motd_nope", "--quit-after=14") + $opts)
    $n = 0
    while ((Read-Log $s) -notmatch "First runs the match now" -and $n -lt 40) { Start-Sleep -Milliseconds 250; $n++ }
    $old = Start-Godot "V_old" (@("--name=Oldie", "--fake-version=0.9.0", "--quit-after=20") + $opts)
    $user = Start-Godot "V_user" (@("--name=User", "--bot-chat=/gravity_on|/login_wrong", "--quit-after=18") + $opts)
    $adm = Start-Godot "V_admin" (@("--name=Admin", "--login=vpass", "--bot-chat=/hide_45|/bots_2", "--quit-after=18") + $opts)
    $solo = Start-Godot "V_solo" @("--host", "--name=Solo", "--bot", "--port=$($port + 300)", "--autostart=1",
        "--hide-time=2", "--hold-results=16", "--quit-after=8")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $first, $old, $user, $adm, $solo)
        Check ((Read-Log $solo) -match "a round needs at least 2 players \(1 here\)") "V: a solo host was not told it needs 2 players"
        Check ((Read-Log $solo) -notmatch "Round 1 on") "V: a solo host started a round with no hunters"
        Check ((Read-Log $solo) -match "results card: 16 score row\(s\) in 2 column\(s\)") "V: a 16-player results card did not list everyone in two columns"
        $st = Read-Log $s
        Check ($st -match "refused Oldie: version 0\.9\.0") "V: the server let in a client with another build"
        Check ($st -notmatch "Oldie joined") "V: the client with another build joined anyway"
        Check ((Read-Log $old) -match "Version mismatch: the host runs") "V: the other build was not told about the mismatch"
        Check ($st -match "First runs the match now \(first in\)") "V: the first player does not run the match"
        Check ((Read-Log $first) -match "First: we run the match now") "V: the first player was not told"
        Check ($st -match "Night: on" -and $st -match "3 rounds per match") "V: the first player's /night on and /rounds 3 did not work"
        Check ($st -match "command refused for First: /motd \(for admins only\)") "V: the first player changed the server's welcome message"
        Check ($st -match "command refused for User: /gravity") "V: the second player ran a command on the dedicated server"
        Check ($st -notmatch "Low gravity: on") "V: the second player's /gravity on was applied"
        Check ($st -match "(User|Admin) runs the match now \(next in line\)") "V: nobody took over when the first player left"
        Check ($st -match "everyone left: match settings back to the server's own \([1-9]") "V: the server kept the players' settings after they left"
        Check ($st -match "wrong admin password from User") "V: a wrong /login was not refused"
        Check ($st -match "Admin is now an admin") "V: the admin's /login with the right password failed"
        Check ($st -match "Hide time: 45s") "V: the admin's /hide command did not work"
        Check ($st -match "/bots refused on the dedicated server") "V: /bots started bots on a dedicated server"
        foreach ($r in @($s, $first, $user, $adm)) {
            Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "$($r.Name) log has script errors"
        }
    }
    Wait-All @($s, $first, $old, $user, $adm, $solo) 45 $tail
    . $tail
}

# ---------------- Scenario K: School map
if (Want "K") {
    $port = 27800 + (Get-Random -Maximum 200)
    $s = Start-Godot "K_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=3", "--ratio=3",
        "--map=5", "--hide-time=3", "--hunt-time=10", "--last-stand=0", "--first-hunter=Hunter",
        "--quit-after=30")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=35")
    $c1 = Start-Godot "K_hunter" (@("--name=Hunter") + $opts)
    $c2 = Start-Godot "K_propA" (@("--name=PropA") + $opts)
    $c3 = Start-Godot "K_propB" (@("--name=PropB") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        $st = Read-Log $s
        Check ($st -match "built map School") "K: the server never built the School map"
        Check ((Read-Log $c1) -match "built map School") "K: the client never built the School map"
        Check ($st -match "built map School \((9[0-9][0-9]|10[0-9][0-9]|1100) decoys\)") "K: School decoy density is outside 900-1100"
        Check ($st -match "1 hunter vs 2 props") "K: round was not 1 hunter vs 2 props"
    }
    Wait-All @($s, $c1, $c2, $c3) 40 $tail
    . $tail
}

# ---------------- Scenario Q: server movement sanity check
if (Want "Q") {
    $port = 28000 + (Get-Random -Maximum 200)
    $h = Start-Godot "Q_host" (@("--host", "--name=HostBot", "--bot", "--disguise-hack", "--autostart=2", "--map=0",
        "--hide-time=3", "--hunt-time=16", "--last-stand=0", "--first-hunter=Cheater",
        "--port=$port", "--quit-after=44")) # (the lobby waits until both have the map: that alone can take 10 s)
    Start-Sleep -Seconds 2
    $c = Start-Godot "Q_cheater" (@("--join=127.0.0.1", "--name=Cheater", "--bot", "--teleport-hack", "--fire-hack",
        "--port=$port", "--quit-on-disconnect", "--quit-after=40"))
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($h, $c)
        Check-Rounds $h; Check-Rounds $c
        Check ((Read-Log $h) -match "move check:") "Q: the server never detected the teleport hack"
        Check ((Read-Log $c) -match "teleport hack stopped") "Q: the client was never snapped back"
        Check ((Read-Log $h) -match "fire-rate check: Cheater sent shots too fast \(1\d refused\)") "Q: the server accepted a burst of 20 AK shots"
        Check ((Read-Log $h) -match "refused HostBot's disguise as a .+: no .+ in reach") "Q: the server accepted a disguise from out of reach"
        Check ((Read-Log $h) -match "HostBot: disguise refused") "Q: the prop was not told its disguise was refused"
    }
    Wait-All @($h, $c) 55 $tail
    . $tail
}

# ---------------- Scenario R: late joiners spectate until the next round
if (Want "R") {
    $port = 28200 + (Get-Random -Maximum 200)
    $opts = @("--port=$port", "--bot", "--map=0", "--hide-time=3", "--hunt-time=8", "--last-stand=0",
        "--rounds=2", "--quit-after=48")
    $h = Start-Godot "R_host" (@("--host", "--name=HostBot", "--autostart=2") + $opts)
    Start-Sleep -Seconds 2
    $c1 = Start-Godot "R_early" (@("--join=127.0.0.1", "--name=Early") + $opts)
    Start-Sleep -Seconds 8 # round 1 hunt is running now
    $c2 = Start-Godot "R_late" (@("--join=127.0.0.1", "--name=Late") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($h, $c1, $c2)
        Check-Rounds $h; Check-Rounds $c1; Check-Rounds $c2
        Check ((Read-Log $h) -match "late join: Late") "R: the server never logged the late join"
        Check ((Read-Log $c2) -match "late join - spectating") "R: the late client never knew it spectates"
        Check ((Read-Log $h) -match "Round 2 on") "R: round 2 never started"
        Check ((Read-Log $c2) -match "Round 2 on") "R: the late joiner never played round 2"
        Check ((Read-Log $h) -match "No map votes - next map:") "R: the empty map vote did not rotate the map"
    }
    Wait-All @($h, $c1, $c2) 60 $tail
    . $tail
}

# ---------------- Scenario Y: a late joiner gets the decoy copies dropped before it arrived
if (Want "Y") {
    $port = 28600 + (Get-Random -Maximum 200)
    $s = Start-Godot "Y_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=1", "--allow-solo",
        "--map=0", "--hide-time=3", "--hunt-time=30", "--auto-taunt=6", "--quit-after=26")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=26")
    $c1 = Start-Godot "Y_prop" (@("--name=Hider", "--bot-clone", "--bot-freeze", "--no-taunt") + $opts)
    Start-Sleep -Seconds 12 # the calm hunt (no hunters) is running and the clone is standing
    $c2 = Start-Godot "Y_late" (@("--name=Late") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2)
        $st = Read-Log $s
        Check ($st -match "(?s)Hider dropped a decoy clone.*late join: Late") "Y: no decoy clone stood before the late join"
        Check ($st -match "late join: sent 1 decoy copy to Late") "Y: the late joiner was not sent the decoy copy"
        Check ((Read-Log $c2) -match "Late: got a decoy copy from before joining") "Y: the late joiner never built the earlier decoy copy"
        Check ($st -match "Hider auto-taunted \(frozen\)") "Y: a frozen prop was never auto-taunted"
    }
    Wait-All @($s, $c1, $c2) 35 $tail
    . $tail
}

# ---------------- Scenario U: host leaves -> clients back to the menu
if (Want "U") {
    $port = 28600 + (Get-Random -Maximum 200)
    $h = Start-Godot "U_host" @("--host", "--name=HostBot", "--bot", "--port=$port", "--quit-after=8")
    Start-Sleep -Seconds 2
    $c = Start-Godot "U_client" @("--join=127.0.0.1", "--name=ClientBot", "--bot", "--port=$port",
        "--quit-after=16")
    Wait-All @($h, $c) 25 # (no early end: U checks what happens when the host leaves)
    Show @($h, $c)
    $ct = Read-Log $c
    Check ($ct -match "connected, my id is") "U_client never connected"
    Check ($ct -match "back to menu \(Lost connection to the host\.\)") "U: the client did not return to the menu with a clear message"
    Check ($ct -notmatch "SCRIPT ERROR|Parse Error|ERROR:") "U_client log has errors"
    Check ((Read-Log $h) -match "quitting \(quit-after\)") "U: the host never quit"
}

# ---------------- Scenario N: LAN discovery - the menu finds the host's beacon and joins it
if (Want "N") {
    $port = 28800 + (Get-Random -Maximum 200)
    $s = Start-Godot "N_server" @("--dedicated", "--name=LanHost", "--port=$port",
        "--quit-after=20")
    Start-Sleep -Seconds 3 # let the beacon go out a couple of times
    $c = Start-Godot "N_client" @("--discover-join=LanHost", "--name=LanJoin", "--bot",
        "--quit-on-disconnect", "--quit-after=27")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c)
        $st = Read-Log $s
        $ct = Read-Log $c
        Check ($st -match "LAN beacon: broadcasting on UDP \d+ \(game port $port\)") "N: the server never started its LAN beacon"
        Check ($ct -match "LAN discovery listening") "N: the client never opened the discovery port"
        Check ($ct -match "LAN found game: LanHost - .+ - \d+/\d+ - .+ at [\d.]+:$port") "N: the client never found the LAN game with its game port"
        Check ($ct -match "LAN join: LanHost at ") "N: the client did not join through the LAN list"
        Check ($ct -match "connected, my id is") "N: the LAN client never connected"
        Check ($st -match "LanJoin joined") "N: the server never saw the LAN client"
    }
    Wait-All @($s, $c) 35 $tail
    . $tail
}

# ---------------- Scenario F: the Official server button (status check, one-press join, clear failure)
if (Want "F") {
    $port = 29100 + 2 * (Get-Random -Maximum 100)
    $dead = $port + 400 # nothing listens here
    $s = Start-Godot "F_server" @("--dedicated", "--name=Official", "--port=$port", "--status-port=$($port + 1)",
        "--no-lan", "--quit-after=28")
    Start-Sleep -Seconds 3
    $c = Start-Godot "F_join" @("--official=127.0.0.1:${port}:$($port + 1)", "--official-join=5", "--name=OneClick",
        "--bot", "--quit-on-disconnect", "--quit-after=22")
    $d = Start-Godot "F_down" @("--official=127.0.0.1:${dead}:$($dead + 1)", "--official-join=9", "--name=NoServer",
        "--bot", "--quit-on-disconnect", "--quit-after=30")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c, $d)
        $st = Read-Log $s
        $ct = Read-Log $c
        $dt = Read-Log $d
        $ver = ((Get-Content (Join-Path $root "project.godot")) | Select-String 'config/version="([^"]+)"').Matches[0].Groups[1].Value
        Check ($st -match "status queries answered on UDP $($port + 1)") "F: the server never opened its status port"
        Check ($ct -match "official server 127\.0\.0\.1:${port}: online - Official - .+ - \d+/\d+ - .+ - v$([regex]::Escape($ver)) - \d+ ms") "F: the menu never saw the official server online (with its map, players and version)"
        Check ($ct -match "official server: joining 127\.0\.0\.1:$port") "F: the Official server button did not join"
        Check ($ct -match "connected, my id is") "F: the one-press client never connected"
        Check ($st -match "OneClick joined") "F: the server never saw the one-press client"
        Check ($dt -match "official server 127\.0\.0\.1:${dead}: not answering") "F: a dead official server was not shown as not answering"
        Check ($dt -match "The official server is not answering right now\. .+try again in a few seconds\. - quitting") "F: joining a dead official server did not fail with the restart hint"
        foreach ($t in @($st, $ct, $dt)) { Check ($t -notmatch "SCRIPT ERROR|Parse Error") "F: a log has script errors" }
        # The menu's built-in address must point at what the service actually runs.
        $ph = Get-Content (Join-Path $root "scripts/ph.gd") -Raw
        $svc = Get-Content (Join-Path $root "server/prophunt.service") -Raw
        $gp = [regex]::Match($ph, "OFFICIAL_SERVER_PORT := (\d+)").Groups[1].Value
        $sp = [regex]::Match($ph, "OFFICIAL_STATUS_PORT := (\d+)").Groups[1].Value
        Check ($svc -match "--port=$gp " -and $svc -match "--status-port=$sp ") "F: PH.OFFICIAL_SERVER_PORT/OFFICIAL_STATUS_PORT ($gp/$sp) do not match server/prophunt.service"
    }
    Wait-All @($s, $c, $d) 40 $tail
    . $tail
}

# ---------------- Scenario Z: lag compensation (shots checked where the shooter saw the target)
if (Want "Z") {
    $log = Join-Path $logs "Z_check.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/lag_comp_check.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(60000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    $zt = Get-Content $log -Raw -ErrorAction SilentlyContinue
    Check ($zt -match "lag comp check: OK") "Z: lag comp maths failed (see Z_check.log): $(($zt -split "`n" | Select-String 'FAIL') -join '; ')"
    $ratios = @{}
    foreach ($mode in @("comp", "nocomp")) {
        $port = 29500 + (Get-Random -Maximum 200)
        $extra = if ($mode -eq "comp") { "--lag-comp-assume=200" } else { "--no-lag-comp" }
        # Playground (open park): the hunter stands 6 m from a prop that walks left and right.
        $s = Start-Godot "Z_${mode}_server" @("--dedicated", "--name=Server", "--port=$port", "--map=4", "--autostart=2",
            "--hide-time=3", "--hunt-time=45", "--first-hunter=Hunter", "--last-stand=0", "--lag-log", $extra, "--quit-after=40")
        Start-Sleep -Seconds 3
        $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=38")
        $h = Start-Godot "Z_${mode}_hunter" (@("--name=Hunter", "--lag-test=hunter", "--place=0.8,5.2,0", "--shot-delay=200") + $opts)
        $m = Start-Godot "Z_${mode}_prop" (@("--name=Mover", "--lag-test=prop", "--place=0.8,-1,0") + $opts)
        Wait-All @($s, $h, $m) 50
        Show @($s, $h, $m)
        $st = Read-Log $s
        $ht = Read-Log $h
        Check ($ht -match "lag test: first shot at Mover, [\d.]+ m away, line of sight clear") "Z ($mode): the hunter had no clear shot at the prop"
        Check (((Read-Log $m) -match "lag test: prop at")) "Z ($mode): the prop never took its place"
        $shots = ([regex]::Matches($st, "lag shot: Hunter -> ")).Count
        $hits = ([regex]::Matches($st, "lag shot: Hunter -> hit Mover")).Count
        Check ($shots -ge 6) "Z ($mode): only $shots shots reached the server (want 6+)"
        $ratios[$mode] = if ($shots -gt 0) { $hits / $shots } else { 0 }
        Write-Host "Z ($mode): $hits of $shots shots hit"
        foreach ($t in @($st, $ht)) { Check ($t -notmatch "SCRIPT ERROR|Parse Error") "Z ($mode): a log has script errors" }
        if ($mode -eq "comp") {
            Check ($st -match "lag comp: Hunter's shots rewound 2\d\d ms \(ping 2\d\d ms\)") "Z: the server never rewound the hunter's shots by its ping"
        } else {
            Check ($st -notmatch "lag comp: ") "Z: --no-lag-comp still rewound shots"
        }
    }
    Check ($ratios["comp"] -ge 0.8) "Z: with lag compensation only $([int]($ratios['comp'] * 100))% of shots at the moving prop hit (want 80%+)"
    Check ($ratios["nocomp"] -le 0.5) "Z: without lag compensation $([int]($ratios['nocomp'] * 100))% still hit - the test no longer shows the lag (want 50% or less)"
}

# ---------------- Scenario X: taunt wheel sizes, first-time tips, tuning
if (Want "X") {
    $log = Join-Path $logs "X_tuning.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/tuning_check.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(60000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    $xt = Get-Content $log -Raw -ErrorAction SilentlyContinue
    Check ($xt -match "tuning check: OK") "X: tuning check failed (see X_tuning.log): $(($xt -split "`n" | Select-String 'FAIL') -join '; ')"
    # every gun file of scripts/guns/ complete, in its own place, with its model, grips and sounds (1.31.2, tools/gun_check.gd)
    $glog = Join-Path $logs "X_guns.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/gun_check.gd") `
        -RedirectStandardOutput $glog -RedirectStandardError "$glog.err" -PassThru -NoNewWindow
    $p.WaitForExit(60000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    $gt = Get-Content $glog -Raw -ErrorAction SilentlyContinue
    Check ($gt -match "gun check: OK \(\d+ guns\)") "X: gun check failed (see X_guns.log): $(($gt -split "`n" | Select-String 'gun check: ' | Select-Object -First 4) -join '; ')"
    $port = 29800 + (Get-Random -Maximum 150)
    $s = Start-Godot "X_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=2", "--hide-time=4",
        "--hunt-time=40", "--first-hunter=Watcher", "--last-stand=0", "--quit-after=64", "--map=0", "--spawn-pair=0",
        "--taunt-near=999") # (1.32.0) a taunt far from every hunter pays 1 point: here every size must pay its own
    Start-Sleep -Seconds 3
    $opts = @("--join=127.0.0.1", "--port=$port", "--tips", "--occlusion-log", "--quit-on-disconnect", "--quit-after=62")
    $h = Start-Godot "X_hunter" (@("--name=Watcher") + $opts) # no --bot: stands still, never shoots
    $t = Start-Godot "X_prop" (@("--name=Taunter", "--bot", "--no-taunt", "--bot-taunt=3,2,1") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $h, $t)
        $st = Read-Log $s
        $ht = Read-Log $h
        $tt = Read-Log $t
        Check ($st -match "Taunter taunted big \(\+3\)") "X: a big taunt did not score +3"
        Check ($st -match "Taunter taunted medium \(\+2\)") "X: a medium taunt did not score +2"
        Check ($st -match "Taunter taunted small \(\+1\)") "X: a small taunt did not score +1"
        Check ($st -match "Taunter: taunt refused \(cooling down\)") "X: a taunt straight after another was not refused"
        Check ($ht -match "Taunter taunted \(big, 3 sounds\)" -and $ht -match "Taunter taunted \(medium, 2 sounds\)" `
            -and $ht -match "Taunter taunted \(small, 1 sound\)") "X: the hunter did not hear the three taunt sizes"
        Check ($st -match "Loudmouth: Taunter \(3 taunts\)") "X: the round awards did not count the three taunts"
        foreach ($i in 1..3) {
            Check ($tt -match "Taunter: tip \(prop $i/5\)") "X: the prop never got tip $i of 5"
            Check ($ht -match "Watcher: tip \(hunter $i/3\)") "X: the hunter never got tip $i of 3"
        }
        Check ($tt -match "Taunter: tip \(prop 4/5\)") "X: the prop never got tip 4 of 5"
        Check ($tt -match "Taunter: tip \(prop 5/5\)") "X: the prop never got tip 5 of 5"
        Check ($tt -match "tips done \(prop\)") "X: the prop's tips never finished"
        # 1.18.0 sound: the hunt track is muffled while props hide and opens up for the hunt; the last 30 s
        # add the intensity layer; footsteps/taunts through walls are quieter (props hide in the main hall,
        # the hunter starts in the staging room).
        Check ($ht -match "music: hiding cue \(muffled\)" -and $ht -match "music: the hunt opens up") "X: no separate hiding music cue"
        Check ($ht -match "music: last 30 s intensity layer on") "X: the last 30 s intensity layer never started"
        Check (($ht + $tt) -match "sfx occluded: (taunt\d|step|scrape)\S* behind [12] walls?") "X: no footstep or taunt was muffled by a wall"
        Check ($ht -match "tips done \(hunter\)") "X: the hunter's tips never finished"
        foreach ($x in @($st, $ht, $tt)) { Check ($x -notmatch "SCRIPT ERROR|Parse Error") "X: a log has script errors" }
    }
    Wait-All @($s, $h, $t) 75 $tail
    . $tail
}

# ---------------- Scenario P: dedicated lobby countdown, join/leave lines, void round, auto hunt time
if (Want "P") {
    $port = 30000 + (Get-Random -Maximum 150)
    $s = Start-Godot "P_server" @("--dedicated", "--name=Server", "--port=$port", "--map=0", "--autostart=2",
        "--lobby-countdown=8", "--hide-time=4", "--first-hunter=Quitter", "--last-stand=0", "--net-stats", "--quit-after=55")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--bot-hold-fire", "--quit-on-disconnect")
    $a = Start-Godot "P_A" (@("--name=Alpha", "--brightness=1.3", "--quit-after=52") + $opts)
    Start-Sleep -Seconds 3
    $b = Start-Godot "P_B" (@("--name=Bravo", "--quit-after=48") + $opts)
    Start-Sleep -Seconds 4
    $q = Start-Godot "P_Q" (@("--name=Quitter", "--quit-after=24") + $opts) # the hunter leaves mid hunt
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $a, $b, $q)
        $st = Read-Log $s
        $at = Read-Log $a
        $qt = Read-Log $q
        Check ($st -match "lobby countdown: 8 s \(2 players\)") "P: the lobby countdown did not start with 2 players"
        Check ($st -match "lobby countdown: 8 s \(3 players\)") "P: the lobby countdown did not start over when a third player joined"
        Check ($at -match "feed: Bravo joined" -and $at -match "feed: Quitter joined") "P: no 'X joined' lines in the feed"
        Check ($at -match "feed: Quitter left") "P: no 'X left' line in the feed"
        Check ($qt -notmatch "feed: Quitter joined") "P: a joining player was told it joined"
        Check ($st -match "hunt time: 180 s \(Warehouse Block 180 s \+ 0 s for 2 props\)") "P: the automatic hunt time was not the map's"
        $sp = [regex]::Match($st, "round spawns: pair \d of 4 - props in .+, hunters in .+, ([\d.]+) m apart")
        Check ($sp.Success) "P: no spawn pair was picked"
        if ($sp.Success) { Check ([double]$sp.Groups[1].Value -ge 30.0) "P: props and hunters spawned only $($sp.Groups[1].Value) m apart" }
        Check ($st -match "round 1 void: Round void - every hunter left") "P: the round was not voided when its only hunter left"
        $sc = [regex]::Match($st, "scores: (.+)")
        Check ($sc.Success -and $sc.Groups[1].Value -match "Alpha=0" -and $sc.Groups[1].Value -match "Bravo=0") "P: props got points from a void round ($($sc.Groups[1].Value))"
        Check ($at -match "Alpha: round void") "P: the clients were not told the round was void"
        Check ($at -match "brightness 1\.30 on [1-9]") "P: the brightness setting was not applied to the map"
        $net = [regex]::Matches($st, "net: ([\d.]+) KB/s sent")
        Check ($net.Count -ge 1) "P: no network traffic was logged"
        foreach ($n in $net) { Check ([double]$n.Groups[1].Value -lt 40.0) "P: the server sent $($n.Groups[1].Value) KB/s with 3 players (want under 40)" }
        foreach ($x in @($st, $at, $qt)) { Check ($x -notmatch "SCRIPT ERROR|Parse Error") "P: a log has script errors" }
    }
    Wait-All @($s, $a, $b, $q) 70 $tail
    . $tail
}

# ---------------- Scenario RL: reload, out hunters, found props joining the hunters
if (Want "RL") {
    $port = 30200 + (Get-Random -Maximum 150)
    $s = Start-Godot "RL_server" @("--dedicated", "--name=Server", "--port=$port", "--map=0", "--autostart=5", "--ratio=2",
        "--hide-time=6", "--hunt-time=45", "--first-hunter=Gunner", "--last-stand=0", "--found-join=1",
        "--kill-player=@hunter,@prop", "--quit-after=60")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--quit-on-disconnect", "--quit-after=57")
    $g = Start-Godot "RL_gunner" (@("--name=Gunner", "--bot-reload", "--reload-cancel", "--trigger-reload") + $opts)
    $others = @()
    # Only the Gunner shoots, so the found prop's round lasts long enough for it to come back as a hunter.
    foreach ($n in @("Pat", "Quin", "Rae", "Sam")) { $others += Start-Godot "RL_$n" (@("--name=$n", "--bot-freecam", "--bot-hold-fire") + $opts) }
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show (@($s, $g) + $others)
        $st = Read-Log $s
        $gt = Read-Log $g
        $c = [regex]::Match($st, "Gunner cancelled the AK reload \(switched weapon, (\d+) rounds kept\)")
        Check ($c.Success) "RL: switching weapon did not cancel the AK reload"
        $back = [regex]::Match($gt, "back to the AK with (\d+) rounds")
        Check ($back.Success) "RL: the hunter never switched back to the AK"
        if ($c.Success -and $back.Success) {
            Check ([int]$c.Groups[1].Value -gt 0 -and $back.Groups[1].Value -eq $c.Groups[1].Value) "RL: the AK did not keep its rounds through a cancelled reload ($($c.Groups[1].Value) -> $($back.Groups[1].Value))"
        }
        Check ($gt -match "empty AK - auto reload") "RL: an empty AK did not reload on the trigger"
        Check ($st -match "Gunner reloaded the AK") "RL: the trigger reload never finished"
        Check ($st -match "test hook: killed \S+ \(Hunter\)") "RL: the second hunter was not taken out"
        Check ($st -match "test hook: killed \S+ \(Prop\)") "RL: no prop was found"
        $joined = [regex]::Match($st, "(\S+) was found and joins the hunters")
        Check ($joined.Success) "RL: a found prop did not join the hunters (host option on)"
        Check ($st -match "round 1 over" -and $st.IndexOf("was found and joins the hunters") -lt $st.IndexOf("round 1 over")) "RL: the found prop did not join the hunters in round 1"
        $out = $null
        foreach ($o in $others) { if ((Read-Log $o) -match "out hunter - watching hunters only") { $out = $o } }
        Check ($out -ne $null) "RL: the killed hunter was not limited to watching hunters"
        if ($out -ne $null) {
            $ot = Read-Log $out
            $ot = $ot.Substring($ot.IndexOf("out hunter - watching hunters only")) # only while out as a hunter
            $end = $ot.IndexOf("phase -> ")
            if ($end -gt 0) { $ot = $ot.Substring(0, $end) }
            Check ($ot -match "free cam refused \(out hunter\)") "RL: an out hunter could fly the free camera"
            foreach ($w in [regex]::Matches($ot, "watching (\S+) \((\w+)\)")) {
                Check ($w.Groups[2].Value -eq "Hunter") "RL: an out hunter watched a $($w.Groups[2].Value) ($($w.Groups[1].Value))"
            }
            foreach ($l in [regex]::Matches($ot, "spectator label: (.+)")) {
                Check (@("Gunner", "Pat", "Quin", "Rae", "Sam") -contains $l.Groups[1].Value.Trim()) "RL: an out hunter saw a prop's label ($($l.Groups[1].Value.Trim()))"
            }
        }
        foreach ($x in (@($st, $gt) + ($others | ForEach-Object { Read-Log $_ }))) { Check ($x -notmatch "SCRIPT ERROR|Parse Error") "RL: a log has script errors" }
    }
    Wait-All (@($s, $g) + $others) 75 $tail
    . $tail
}

# ---------------- Scenario O: room names - no two separate areas of a map share a name
if (Want "O") {
    $log = Join-Path $logs "O_rooms.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/room_names.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(90000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    $st = Get-Content $log -Raw -ErrorAction SilentlyContinue
    Check ($st -match "room names: OK") "O: duplicate room names (see O_rooms.log): $(($st -split "`n" | Select-String 'DUPLICATE') -join '; ')"
    Check ($st -notmatch "SCRIPT ERROR") "O: room name check had script errors"
    # 1.15.0 polish: every map keeps 85%+ of its fake props within 8 m of a look-alike (the twin pass).
    $log = Join-Path $logs "O_lookalike.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/lookalike_audit.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(240000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    $st = Get-Content $log -Raw -ErrorAction SilentlyContinue
    $rows = [regex]::Matches($st, "lookalike: ([^:]+): \d+ decoys, (\d+)% with a twin")
    Check ($rows.Count -eq 6) "O: the look-alike audit did not report all six maps"
    foreach ($r in $rows) {
        Check ([int]$r.Groups[2].Value -ge 85) "O: $($r.Groups[1].Value) has only $($r.Groups[2].Value)% of props with a look-alike within 8 m (want 85%+)"
    }
    Check (([regex]::Matches($st, "twin pass: \d+ look-alikes added")).Count -eq 6) "O: the twin pass did not run on every map"
    Check ($st -notmatch "SCRIPT ERROR") "O: look-alike audit had script errors"
    # 1.18.0: every map's spawn pairs (room for 16 props / 9 hunters, reachable, 30 m+ apart).
    $log = Join-Path $logs "O_spawns.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/spawn_check.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(600000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    $st = Get-Content $log -Raw -ErrorAction SilentlyContinue
    Check ($st -match "spawn check: OK \((\d+) pairs on 13 maps\)") "O: spawn check failed (see O_spawns.log): $(($st -split "`n" | Select-String 'FAIL') -join '; ')"
    Check ($st -notmatch "SCRIPT ERROR") "O: spawn check had script errors"
    # 1.15.0 polish: a hunter walking into a pair of shoes on the Playground steps over them
    # (before the step-up the capsule stopped dead at x 2.23).
    $w = Start-Godot "O_walk" @("--host", "--name=Walker", "--map=4", "--practice-bots=1", "--autostart=2",
        "--first-hunter=Walker", "--hide-time=1", "--walk-test=0.8,5.2,-90", "--quit-after=12",
        "--bind=shoot:-8,weapon_3:-4") # mouse buttons are bindable (1.15.0): Mouse 4, Wheel up
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        $wt = Read-Log $w
        $m = [regex]::Match($wt, "walk test: end \((-?[\d.]+), ")
        Check ($m.Success) "O: the walk test never finished"
        Check ($wt -match "bind: shoot -> Mouse 4" -and $wt -match "bind: weapon_3 -> Wheel up") "O: mouse buttons could not be bound"
        if ($m.Success) { Check ([double]$m.Groups[1].Value -ge 3.0) "O: the hunter snagged on the shoe pair (stopped at x $($m.Groups[1].Value), want 3.0+)" }
        Check ($wt -notmatch "SCRIPT ERROR") "O: walk test had script errors"
    }
    Wait-All @($w) 40 $tail
    . $tail
}

# ---------------- Scenario MC: map mistakes (1.21.0), and the checker's own self-test
if (Want "MC") {
    foreach ($run in @(@("MC_selftest", "--self-test", "map check self-test: OK \(11 kinds"), @("MC_maps", "--maps=0,1,2,3,4,5", "map check: OK \(6 maps"))) {
        $log = Join-Path $logs "$($run[0]).log"
        $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/map_check.gd", "--", $run[1]) `
            -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
        $p.WaitForExit(600000) | Out-Null
        if (-not $p.HasExited) { $p.Kill() }
        $st = Get-Content $log -Raw -ErrorAction SilentlyContinue
        $er = Get-Content "$log.err" -Raw -ErrorAction SilentlyContinue
        $said = ($st -split "`n" | Select-String 'FAIL') -join '; '
        Check ($st -match $run[2]) "MC: $($run[0]) failed (see $($run[0]).log): $said"
        Check ("$st$er" -notmatch "SCRIPT ERROR") "MC: $($run[0]) had script errors"
    }
}

# ---------------- Scenario MN: the main menu in a window - music, into a game and back, closing without a crash
if (Want "MN") {
    $port = 29400 + (Get-Random -Maximum 200)
    $h = Start-Godot "MN_host" @("--host", "--name=TuneHost", "--port=$port", "--map=3", "--quit-after=20")
    foreach ($run in @(@("MN_menu", "--no-lan", "--quit-after=6"), @("MN_trip", "--discover-join=TuneHost", "--quit-after=32"))) {
        $log = Join-Path $logs "$($run[0]).log"
        $p = Start-Process -FilePath $Godot -ArgumentList @("--path", $root, "--resolution", "480x270", "--",
            "--name=$($run[0])", "--graphics=low", $run[1], $run[2]) `
            -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
        $null = $p.Handle # without this Windows PowerShell forgets the exit code
        $p.WaitForExit(90000) | Out-Null
        if (-not $p.HasExited) { $p.Kill() }
        $p.WaitForExit()
        $mt = Read-Log @{ Log = $log }
        Check ($p.ExitCode -eq 0) "MN: $($run[0]) crashed while closing (exit code $($p.ExitCode))"
        Check ($mt -match "sfx file: menu_loop") "MN: $($run[0]) did not load the menu music"
        Check ($mt -notmatch "SCRIPT ERROR|ERROR:") "MN: $($run[0]) log has errors"
        if ($run[0] -eq "MN_trip") {
            Check ($mt -match "(?s)menu: music on.*menu: music off.*music -> lobby_loop.*back to menu.*menu: music on") "MN: the menu music did not stop for the game and come back after it"
        }
    }
    Wait-All @($h) 30
}

# ---------------- Scenario IN: infection, the play of the round, experience
if (Want "IN") {
    $port = 30400 + (Get-Random -Maximum 150)
    $s = Start-Godot "IN_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=0", "--autostart=4", "--ratio=4",
        "--hide-time=5", "--hunt-time=40", "--rounds=1", "--infection", "--first-hunter=Gunner", "--kill-player=Pat,Quin",
        "--kill-after=4", "--call-quiet=3", "--quit-after-rounds=1", "--quit-after=140")
    Start-Sleep -Seconds 2
    $cl = @()
    foreach ($n in @("Gunner", "Pat", "Quin", "Rae")) {
        $how = if ($n -eq "Gunner") { "--bot-hold-fire" } else { "--bot-seek" } # (the found props get the time to turn)
        $how = @($how); if ($n -eq "Pat" -or $n -eq "Quin") { $how += "--bot-freecam" } # (found, they try to fly off)
        $cl += Start-Godot "IN_$n" (@("--join=127.0.0.1", "--port=$port", "--name=$n", "--bot", "--xp=60", "--quit-on-disconnect", "--quit-after=138") + $how)
    }
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show (@($s) + $cl)
        $st = Read-Log $s
        Check ($st -match "infection round: 1 hunter to start with") "IN: --infection did not start an infection round"
        if ($st -match "test hook: killed Pat") {
            Check ($st -match "Pat is infected and hunts now!") "IN: a found prop did not turn into a hunter"
            # found, and a hunter in 4 s: they must not see before that where the last survivor runs to
            $t = Read-Log ($cl | Where-Object { $_.Name -eq "IN_Pat" })
            Check ($t -match "Pat: a hunter soon - watching hunters only") "IN: Pat, a hunter in a moment, may watch anybody"
            Check ($t -match "Pat: free cam refused \(a hunter soon\)") "IN: Pat, a hunter in a moment, was not refused the free camera"
        }
        foreach ($c in $cl) { Check ((Read-Log $c) -notmatch "free cam on|watching through the sniper's eyes") "IN: $($c.Name) saw where the last survivor is" }
        Check ($st -match "\S+ was found and joins the hunters") "IN: nobody joined the hunters"
        Check ($st -match "LAST STAND! \S+ is the last survivor and got a sniper rifle!") "IN: the last survivor did not get the rifle"
        Check ($st -notmatch "the hunters are told") "IN: a room was called in an infection (the infected know where everybody hid)"
        Check ($st -match "round 1 over|match results") "IN: the round never ended"
        Check ($st -match "play of the round: \S+ .+\(\w+, [\d.]+ s ago, [\d.]+ s long\)") "IN: the server picked no play of the round"
        foreach ($c in $cl) {
            $t = Read-Log $c
            Check ($t -match "\w+: play of the round: ") "IN: $($c.Name) was not told the play of the round"
            Check ($t -match "\+\d+ experience \(level \d+\)") "IN: $($c.Name) earned no experience"
        }
        foreach ($r in (@($s) + $cl)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "IN: $($r.Name) had script errors" }
    }
    Wait-All (@($s) + $cl) 150 $tail
    . $tail
}

# ---------------- Scenario MI: thrown voices and ghosts (the ghost needs lamps, so it runs in a small window)
if (Want "MI") {
    $port = 30600 + (Get-Random -Maximum 150)
    $s = Start-Godot "MI_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=2", "--autostart=4", "--ratio=4",
        "--hide-time=3", "--hunt-time=34", "--last-stand=0", "--first-hunter=Hank", "--kill-player=Ghosty", "--kill-after=7", "--kill-show",
        "--quit-after-rounds=1", "--quit-after=80")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--no-taunt", "--quit-on-disconnect", "--quit-after=78")
    $cl = @(Start-Godot "MI_hunter" (@("--name=Hank", "--bot", "--bot-hold-fire") + $opts))
    foreach ($n in @("Pia", "Pim")) { $cl += Start-Godot "MI_$n" (@("--name=$n", "--bot", "--bot-freeze") + $opts) }
    $log = Join-Path $logs "MI_ghost.log"
    $all = @("--path", $root, "--resolution", "640x360", "--position", "40,40", "--audio-driver", "Dummy", "--",
        "--name=Ghosty", "--mischief-test", "--graphics=low") + $opts
    $p = Start-Process -FilePath $Godot -ArgumentList $all -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $cl += @{ Name = "MI_ghost"; Proc = $p; Log = $log }
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show (@($s) + $cl)
        $st = Read-Log $s
        Check ($st -match "Ghosty threw its voice [\d.]+ m away \(1 left\)") "MI: the prop did not throw its voice"
        Check ($st -match "Ghosty refused: voice again too soon") "MI: a second thrown voice was accepted at once"
        Check (([regex]::Matches($st, "Ghosty threw its voice")).Count -eq 1) "MI: more than one voice was thrown"
        Check ($st -match "ghost Ghosty: lamps") "MI: the ghost could not make the lamps flicker"
        Check ($st -match "ghost Ghosty: rattle \((tips a )?fake prop\)") "MI: the ghost could not rattle a fake prop" # (1.32.0: a rattle may tip it over)
        Check ((Read-Log @{ Log = $log }) -match "broke into ([5-9]|[1-3]\d) pieces") "MI: the found prop did not break into its pieces on the screen (see MI_ghost.log)"
        foreach ($c in $cl) {
            $t = Read-Log $c
            Check ($t -match "a voice came from ") "MI: $($c.Name) never heard the thrown voice"
            Check ($t -match "haunted \(lamp\)" -and $t -match "haunted \(rattle\)") "MI: $($c.Name) never heard the ghost"
        }
        foreach ($r in (@($s) + $cl)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "MI: $($r.Name) had script errors" }
    }
    Wait-All (@($s) + $cl) 90 $tail
    . $tail
}

# ---------------- Scenario PK: picking a disguise (1.26.0) - the sums on every map, then a person with the real key and wheel
if (Want "PK") {
    $log = Join-Path $logs "PK_maps.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/pick_check.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(600000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    $mt = Read-Log @{ Log = $log }
    Check ($mt -match "pick check: OK") "PK: a prop player often gets the wrong thing (see PK_maps.log)"
    Check ($mt -notmatch "SCRIPT ERROR") "PK: pick_check.gd had script errors"
    $port = 31000 + (Get-Random -Maximum 150)
    $s = Start-Godot "PK_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=3", "--autostart=1", "--allow-solo",
        "--hide-time=60", "--hunt-time=20", "--quit-after=75")
    Start-Sleep -Seconds 2
    $c = Start-Godot "PK_picker" @("--join=127.0.0.1", "--port=$port", "--name=Picker", "--pick-test=9", "--quit-on-disconnect", "--quit-after=73")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c)
        $st = Read-Log $s
        $ct = Read-Log $c
        Check ($ct -match "pick test done: (\d+) of (\d+) became what was marked, wheel (\d+) of (\d+)") "PK: the picking test never finished"
        if ($Matches -and $Matches.Count -eq 5) {
            Check ([int]$Matches[2] -ge 5 -and $Matches[1] -eq $Matches[2]) "PK: only $($Matches[1]) of $($Matches[2]) presses gave the thing that was marked"
            Check ([int]$Matches[4] -ge 1 -and $Matches[3] -eq $Matches[4]) "PK: the mouse wheel worked $($Matches[3]) of $($Matches[4]) times"
        }
        Check ($ct -match "wanted .+ \(look-alike\), marked") "PK: no shelf stock was tried"
        Check ($st -notmatch "refused Picker's disguise") "PK: the server refused a disguise that was marked"
        foreach ($r in @($s, $c)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "PK: $($r.Name) had script errors" }
    }
    Wait-All @($s, $c) 90 $tail
    . $tail
}

# ---------------- Scenario HB: shots hit what they look like they hit, grenades bounce and stop (1.27.0), people walk like people, props break into good pieces (1.29.0)
if (Want "HB") {
    foreach ($run in @(@("hit_shape_check", "hit shape check: OK"), @("grenade_check", "grenade check: OK"), @("tumble_check", "tumble check: OK"), @("ragdoll_check", "ragdoll check: OK"), @("walk_preview", "walk check: OK"), @("break_check", "break check: OK"))) {
        $log = Join-Path $logs "HB_$($run[0]).log"
        $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/$($run[0]).gd") `
            -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
        $p.WaitForExit(300000) | Out-Null
        if (-not $p.HasExited) { $p.Kill() }
        $ht = Read-Log @{ Log = $log }
        Check ($ht -match [regex]::Escape($run[1])) "HB: $($run[0]) failed (see HB_$($run[0]).log)"
        Check ($ht -notmatch "SCRIPT ERROR") "HB: $($run[0]).gd had script errors"
    }
}

# ---------------- Scenario RU: the rules of 1.27.0 - a lone hunter comes back once, side jobs, points in the jar, even turns
if (Want "RU") {
    $log = Join-Path $logs "RU_sums.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/rules_check.gd") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(60000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    Check ((Read-Log @{ Log = $log }) -match "rules check: OK") "RU: the sums for even hunter turns are wrong (see RU_sums.log)"
    $port = 31400 + (Get-Random -Maximum 150)
    $s = Start-Godot "RU_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=2", "--autostart=4", "--ratio=4",
        "--hide-time=5", "--hunt-time=90", "--first-hunter=Hunter", "--kill-player=Hunter", "--kill-after=30", "--kill-twice", "--job=tag",
        "--quit-after-rounds=1", "--quit-after=110")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--quit-on-disconnect", "--quit-after=106")
    $h = Start-Godot "RU_hunter" (@("--name=Hunter", "--bot-hold-fire") + $opts)
    $c1 = Start-Godot "RU_prop" (@("--name=Worker", "--bot-freeze", "--job-test") + $opts)
    $c2 = Start-Godot "RU_prop2" (@("--name=Idler", "--bot-freeze") + $opts)
    $c3 = Start-Godot "RU_prop3" (@("--name=Idler2", "--bot-freeze") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $h, $c1, $c2, $c3)
        $st = Read-Log $s
        Check ($st -match "match length: 8 rounds \(set to 6, 4 players, 1 a round\)") "RU: four players did not get a match with even hunter turns"
        Check ($st -match "second life: Hunter is back in") "RU: the lone hunter was not given a second life"
        Check ($st -match "second life: Hunter is back, \d+ hp") "RU: the lone hunter never came back"
        Check ($st -match "round 1 over, winner: Prop") "RU: the round did not end when the hunter fell a second time"
        Check (([regex]::Matches($st, "second life: Hunter is back in")).Count -eq 1) "RU: the hunter got more than one second life"
        Check ($st -match "daring: Worker \+2 \(Side job\)") "RU: a side job was never done"
        Check ($st -match "daring: Worker \+1 \(New hiding place\)") "RU: a new hiding place was not worth a point"
        Check ($st -match "daring: Worker gets its \d+ points") "RU: the jar was not paid out at the end"
        Check ((Read-Log $c1) -match "Side job  \+2") "RU: the prop was not told about its job"
        foreach ($r in @($s, $h, $c1, $c2, $c3)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "RU: $($r.Name) had script errors" }
    }
    Wait-All @($s, $h, $c1, $c2, $c3) 120 $tail
    . $tail
}

# ---------------- Scenario KT: hunter tools - a whistle is answered, a sensor notices a moving prop, a vest and a grenade count
if (Want "KT") {
    $port = 31560 + (Get-Random -Maximum 150)
    $s = Start-Godot "KT_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=2", "--autostart=3", "--ratio=1",
        "--hide-time=8", "--hunt-time=40", "--last-stand=0", "--first-hunter=Whistler", "--spawn-pair=0", "--kit-near", "--quit-after-rounds=1", "--quit-after=80")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--bot-hold-fire", "--quit-on-disconnect", "--quit-after=76")
    $runs = @($s)
    $n = 0
    foreach ($who in @("Whistler", "Sensor1", "Sensor2")) { # (one of the sensor two hides)
        $runs += Start-Godot "KT_$who" (@("--name=$who", "--kit=$(@(2, 3, 3)[$n])", "--kit-test") + $opts)
        $n++
    }
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show $runs
        $st = Read-Log $s
        Check ($st -match "Whistler takes along: Whistle" -and $st -match "takes along: Motion sensors") "KT: no hunter got the tool they asked for"
        Check ($st -match "blows the whistle: \w+ answers from \d+ m") "KT: no prop answered a whistle"
        Check ($st -match "answered the whistle \(\+0\)") "KT: the prop that had to answer did not taunt"
        Check ($st -match "sticks a sensor in") "KT: no sensor was placed"
        Check ($st -match "sensor \d+ in .*: \w+ moved") "KT: a sensor did not notice a prop moving next to it"
        foreach ($r in $runs) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "KT: $($r.Name) had script errors" }
    }
    Wait-All $runs 90 $tail
    . $tail
}

# ---------------- Scenario FF: shot fakes fall over, end up in the same place everywhere and stand up for the next round
if (Want "FF") {
    $port = 31880 + (Get-Random -Maximum 100)
    $s = Start-Godot "FF_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=1", "--autostart=2",
        "--hide-time=4", "--hunt-time=26", "--last-stand=0", "--first-hunter=Hunter", "--tumble-test", "--quit-after-rounds=2", "--quit-after=120")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--bot-hold-fire", "--bot-freeze", "--quit-on-disconnect", "--quit-after=116")
    $c1 = Start-Godot "FF_hunter" (@("--name=Hunter") + $opts)
    $c2 = Start-Godot "FF_prop" (@("--name=Prop") + $opts)
    $until = (Get-Date).AddSeconds(60) # somebody joins after the last of them has come to rest
    while ((Get-Date) -lt $until -and (Read-Log $s) -notmatch "test hook: blast next to") { Start-Sleep -Milliseconds 500 }
    Start-Sleep -Seconds 7
    $c3 = Start-Godot "FF_late" (@("--name=Late") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        $runs = @($s, $c1, $c2, $c3)
        $lies = @{} # run -> thing -> where it lay last in the first round it saw
        foreach ($r in $runs) {
            $lies[$r.Name] = @{}
            $first = ((Read-Log $r) -split "things stand up again")[0]
            foreach ($m in [regex]::Matches($first, "fell: (.+? #\d+) lies at (.+)")) { $lies[$r.Name][$m.Groups[1].Value] = $m.Groups[2].Value.Trim() }
        }
        $all = $lies["FF_server"]
        Check ($all.Count -ge 3) "FF: only $($all.Count) shot fakes fell over on the server"
        Check (@($all.Values | Where-Object { $_ -match "leaning ([3-9]\d|1\d\d)$" }).Count -ge 1) "FF: nothing really fell over"
        foreach ($r in @($c1, $c2, $c3)) {
            foreach ($k in $all.Keys) { Check ($lies[$r.Name][$k] -eq $all[$k]) "FF: $($r.Name) has $k at '$($lies[$r.Name][$k])', the server at '$($all[$k])'" }
        }
        foreach ($r in $runs) {
            Check ((Read-Log $r) -match "things stand up again") "FF: $($r.Name): the fakes did not stand up for the next round"
            Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "FF: $($r.Name) had script errors"
        }
    }
    Wait-All @($s, $c1, $c2, $c3) 130 $tail
    . $tail
}

# ---------------- Scenario KV: a vote to kick, the door stays shut afterwards, and a hunter who is not there sits out
if (Want "KV") {
    $port = 31720 + (Get-Random -Maximum 150)
    $s = Start-Godot "KV_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=2", "--autostart=3",
        "--lobby-countdown=8", "--hide-time=5", "--hunt-time=40", "--first-hunter=Absent", "--away-after=24", "--quit-after-rounds=2", "--quit-after=110")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--bot-hold-fire", "--quit-on-disconnect", "--quit-after=106")
    $a = Start-Godot "KV_alice" (@("--name=Alice", "--votekick=Dora") + $opts)
    $b = Start-Godot "KV_bob" (@("--name=Bob", "--vote=yes") + $opts)
    $c = Start-Godot "KV_carl" (@("--name=Carl", "--vote=yes") + $opts)
    $x = Start-Godot "KV_absent" (@("--name=Absent", "--away-test") + $opts)
    $d = Start-Godot "KV_dora" (@("--name=Dora", "--vote=no") + $opts)
    $d.Proc.WaitForExit(30000) | Out-Null
    $e = Start-Godot "KV_dora2" (@("--name=Dora") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $a, $b, $c, $x, $d, $e)
        $st = Read-Log $s
        Check ($st -match "vote: Alice asks to kick Dora") "KV: the vote did not start"
        Check ($st -match "vote: Dora was voted out \(3 to 0\)") "KV: three of four votes did not kick the player"
        Check ($st -notmatch "vote: Dora says") "KV: the player it was about could vote"
        Check ((Read-Log $d) -match "out: The other players voted you out") "KV: the kicked player was not told why"
        Check ($st -match "refused Dora: kicked before") "KV: the kicked player was let in again"
        Check ((Read-Log $e) -match "out: You were kicked from this game") "KV: the refused player was not told why"
        Check ($st -match "Absent is away \(phase Hunting\)") "KV: a hunter who does nothing was not noticed"
        Check ($st -match "Round void - every hunter left or is away") "KV: the round went on without its only hunter"
        Check ((Read-Log $x) -match "Absent: away") "KV: the absent player was not told"
        Check ($st -notmatch "(Alice|Bob|Carl) is away") "KV: somebody who was there was taken for absent"
        $second = ($st -split "round 1 over")[-1]
        Check ($second -match "hunter look: (Alice|Bob|Carl)" -and $second -notmatch "hunter look: Absent") "KV: the second round picked an absent hunter (or never came)"
        foreach ($r in @($s, $a, $b, $c, $x, $d, $e)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "KV: $($r.Name) had script errors" }
    }
    Wait-All @($s, $a, $b, $c, $x, $d, $e) 120 $tail
    . $tail
}

# ---------------- Scenario LB: who is ready, who hunts next, and everybody builds the map at the same time
if (Want "LB") {
    $port = 32000 + (Get-Random -Maximum 150)
    $s = Start-Godot "LB_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=0", "--autostart=3",
        "--lobby-countdown=60", "--hide-time=3", "--hunt-time=6", "--last-stand=0", "--away-after=20", "--slow-build=5",
        "--admin-password=smokeLB", "--quit-after-rounds=2", "--quit-after=145")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--bot-hold-fire", "--quit-on-disconnect", "--quit-after=140")
    $a = Start-Godot "LB_ann" (@("--name=Ann", "--bot-ready", "--login=smokeLB", "--over-chat=/night_on") + $opts)
    Wait-Text $s "Ann joined" 40 # (she is the first one in: whoever is starts the round with a second press)
    $x = Start-Godot "LB_dan" (@("--name=Dan", "--away-test") + $opts) # never touches anything
    # Bea is the last one to press, when Dan is away already; takes it back, and presses again.
    $b = Start-Godot "LB_bea" (@("--name=Bea", "--bot-ready=26,28,31", "--bot-vote=6") + $opts)
    $c = Start-Godot "LB_cid" (@("--name=Cid", "--bot-ready") + $opts)
    # meanwhile a second server with the game's own countdowns (-1): who runs the match opens its settings while the round
    # counts down, and presses the key as soon as her map is there; the server is slower than her PC, Fay's is slower still.
    $s2 = Start-Godot "LB_hold_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$($port + 200)", "--map=4", "--autostart=2",
        "--lobby-countdown=-1", "--hide-time=3", "--hunt-time=5", "--last-stand=0", "--slow-build=5", "--quit-after-rounds=2", "--quit-after=140")
    Wait-Text $s2 "built map" 40
    $opts2 = @("--join=127.0.0.1", "--port=$($port + 200)", "--bot", "--no-taunt", "--quit-on-disconnect", "--quit-after=135")
    $h = Start-Godot "LB_hold_eve" (@("--name=Eve", "--bot-ready=map", "--open-menu=5", "--menu-closes=12") + $opts2)
    Wait-Text $s2 "Eve joined" 40
    $h2 = Start-Godot "LB_hold_fay" (@("--name=Fay", "--slow-build=14") + $opts2)
    $all = @($s, $x, $a, $b, $c, $s2, $h, $h2)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show $all
        $st = Read-Log $s
        $lobby = ($st -split "phase -> Hiding")[0]
        Check ($lobby -match "Dan is away \(phase Lobby\)") "LB: the player who does nothing was not away yet"
        Check ($lobby -match "(?s)Dan is away.*everybody is ready \(3 players\).*Bea is not ready any more.*the short countdown stopped.*everybody is ready \(3 players\)") "LB: ready, taken back, ready again did not start, stop and start the short countdown (or an absent player blocked it)"
        Check ($lobby -match "lobby countdown: 60 s") "LB: the long countdown was not there"
        Check ([regex]::Matches($st, "phase -> Round over").Count -eq 2) "LB: not both rounds were played (the second one needs the presses from the round-over screen)"
        Check ($st -match "everybody is ready: the round-over screen ends early") "LB: the round-over screen did not end early"
        # who was shown as the next hunter is who hunts, on every screen, and it is somebody else the second time
        $hunted = @()
        foreach ($part in @(($st -split "phase -> Hiding")[0..1])) {
            $told = [regex]::Matches($part, "next hunters: (\w+)")
            $did = [regex]::Matches($part, "hunter look: (\w+)")
            Check ($told.Count -ge 1 -and $did.Count -eq 1) "LB: no hunter was chosen in the lobby"
            if ($told.Count -ge 1 -and $did.Count -ge 1) {
                Check ($told[$told.Count - 1].Groups[1].Value -eq $did[0].Groups[1].Value) "LB: $($told[$told.Count - 1].Groups[1].Value) was to hunt, but $($did[0].Groups[1].Value) did"
                $hunted += $did[0].Groups[1].Value
            }
        }
        Check ($hunted.Count -eq 2 -and $hunted[0] -ne $hunted[1] -and $hunted -notcontains "Dan") "LB: the hunters were $($hunted -join ', ')"
        foreach ($r in @($a, $b, $c)) {
            $parts = (Read-Log $r) -split "phase -> Hiding"
            for ($i = 0; $i -lt $hunted.Count; $i++) {
                $seen = [regex]::Matches($parts[$i], "next hunters on screen: (.+)")
                Check ($seen.Count -ge 1 -and $seen[$seen.Count - 1].Groups[1].Value.Trim() -eq $hunted[$i]) "LB: $($r.Name) was not shown that $($hunted[$i]) hunts in round $($i + 1)"
            }
        }
        foreach ($r in @($s, $x, $a, $b, $c)) {
            $built = [regex]::Matches((Read-Log $r), "built map (.+?) \(")
            Check ($built.Count -eq 2 -and (Read-Log $r) -match "built map School \(\d+ decoys, night\)") "LB: $($r.Name) built $($built.Count) maps for the first map and then School at night (want 2)"
        }
        Check ($st -match "(?s)Map vote: School wins.*our map is there, 3 of 3 players had theirs before us") "LB: the players did not build the map while the server did"
        $ht = Read-Log $s2
        $hl = $ht -split "phase -> Hiding"
        Check ($hl[0] -match "(?s)lobby countdown: 25 s \(2 players\).*Match menu is open: the countdown holds.*Match menu is closed") "LB: before a match the countdown was not 25 s, or did not hold while the Match menu was open"
        Check ($hl.Count -eq 3 -and $hl[1] -match "lobby countdown: 10 s \(2 players\)") "LB: between two rounds the countdown was not 10 s"
        Check ($hl[1] -notmatch "everybody is ready") "LB: one who is ready and one who still loads were taken for everybody"
        # Eve's press in the new map stands while the server still builds its own (1.5 s used to be all it got), and she is told who is behind
        $el = ((Read-Log $h) -split "phase -> Lobby")[-1]
        Check ($el -match "(?s)Waiting for the server to load \| \S+ start now, for everybody.*Waiting for Fay to load \| \S+ start now, for everybody") "LB: Eve was not told that the server, then Fay, is still loading"
        Check ($el -notmatch "(?s)start now, for everybody.*I'm ready") "LB: Eve's press was forgotten while the server built its map"
        foreach ($r in $all) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "LB: $($r.Name) had script errors" }
    }
    Wait-All $all 150 $tail
    . $tail
}

# ---------------- Scenario VO: voice chat by distance
if (Want "VO") {
    $port = 30800 + (Get-Random -Maximum 150)
    $s = Start-Godot "VO_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=0", "--autostart=3", "--ratio=3",
        "--hide-time=3", "--hunt-time=24", "--last-stand=0", "--first-hunter=Ear", "--voice-log", "--quit-after-rounds=1", "--quit-after=70")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--no-taunt", "--quit-on-disconnect", "--quit-after=68")
    $wavs = @((Join-Path $logs "VO_ear.wav"), (Join-Path $logs "VO_other.wav")) # what each of them heard
    foreach ($w in $wavs) { if (Test-Path $w) { Remove-Item $w } }
    $c1 = Start-Godot "VO_hunter" (@("--name=Ear", "--bot-hold-fire", "--voice-log", "--voice-save=$($wavs[0])") + $opts)
    $c2 = Start-Godot "VO_talker" (@("--name=Talker", "--bot-freeze", "--voice-test=res://assets/sfx/vo_hunt_1.ogg") + $opts)
    $c3 = Start-Godot "VO_other" (@("--name=Other", "--bot-freeze", "--voice-log", "--voice-save=$($wavs[1])") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2, $c3)
        foreach ($r in @($s, $c1, $c2, $c3)) { Check-Rounds $r }
        Check ((Read-Log $s) -match "voice: \d+ packets passed on") "VO: the server never passed a voice on"
        Check ((Read-Log $c3) -match "hears Talker \(\d+ packets, from its place\)") "VO: a player near the talker never heard it"
        # (the hunter walks about: whether it comes near enough is luck, so only the other prop's sound is measured)
        Check ((Test-Path $wavs[1]) -and (Get-Item $wavs[1]).Length -gt 100000) "VO: no sound arrived (VO_other.wav)"
    }
    Wait-All @($s, $c1, $c2, $c3) 80 $tail
    . $tail
}

# ---------------- Scenario SK: the server's network socket fails
if (Want "SK") {
    $port = 31000 + (Get-Random -Maximum 150)
    $s = Start-Godot "SK_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=0", "--autostart=2", "--hide-time=3",
        "--hunt-time=6", "--last-stand=0", "--drop-socket=6", "--quit-after-rounds=1", "--quit-after=50")
    $h = Start-Godot "SK_host" @("--host", "--name=Hosty", "--port=$($port + 200)", "--map=0", "--drop-socket=8", "--quit-after=14")
    Start-Sleep -Seconds 12
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=38")
    $c1 = Start-Godot "SK_client1" (@("--name=Ann") + $opts)
    $c2 = Start-Godot "SK_client2" (@("--name=Bo") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $h, $c1, $c2)
        $st = Read-Log $s
        Check ($st -match "(?s)the network socket failed - opening the server again.*dedicated server on port $port") "SK: the server did not open again"
        Check ($st -notmatch "back to menu") "SK: the dedicated server went to the main menu"
        foreach ($r in @($s, $c1, $c2)) { Check-Rounds $r }
        Check ((Read-Log $h) -notmatch "SCRIPT ERROR|Parse Error") "SK: the host's log has errors"
        Check ((Read-Log $h) -match "back to menu \(Your game lost its network connection") "SK: the host was not told its game lost the network"
    }
    Wait-All @($s, $h, $c1, $c2) 60 $tail
    . $tail
}

# ---------------- Scenario SF: the system refuses some of the server's sends, and the game goes on
if (Want "SF") {
    $port = 31600 + (Get-Random -Maximum 150)
    $s = Start-Godot "SF_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=4", "--autostart=2", "--hide-time=3",
        "--hunt-time=6", "--last-stand=0", "--fail-socket=0.1", "--quit-after-rounds=1", "--quit-after=40")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=38")
    $c1 = Start-Godot "SF_client1" (@("--name=Ann") + $opts)
    $c2 = Start-Godot "SF_client2" (@("--name=Bo") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $c1, $c2)
        $st = Read-Log $s
        Check ($st -match "a send or receive failed \(3 so far\), carrying on") "SF: the test made no sends fail"
        Check ($st -notmatch "the network socket failed|giving up") "SF: the server closed after a few failed sends"
        foreach ($r in @($s, $c1, $c2)) { Check-Rounds $r }
    }
    Wait-All @($s, $c1, $c2) 50 $tail
    . $tail
}

# ---------------- Scenario UP: the update button, against tools/release_server.gd
if (Want "SB") {
    # one player's PC, then the server, takes 9 s longer over every map than it says anything: nobody may be dropped for that
    foreach ($who in @("client", "server")) {
        $port = 31780 + (Get-Random -Maximum 150)
        $slow = @("--slow-build=9")
        $s = Start-Godot "SB_server_$who" (@("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=4", "--autostart=2", "--hide-time=3",
            "--hunt-time=5", "--last-stand=0", "--quit-after=100") + $(if ($who -eq "server") { @("--quit-after-rounds=2") + $slow } else { @("--quit-after-rounds=1") }))
        Start-Sleep -Seconds 2
        $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=98")
        $c1 = Start-Godot "SB_slow_$who" (@("--name=Slow") + $opts + $(if ($who -eq "client") { $slow } else { @() }))
        $c2 = Start-Godot "SB_fast_$who" (@("--name=Fast") + $opts)
        $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
            Show @($s, $c1, $c2)
            $st = Read-Log $s
            Check ($(if ($who -eq "client") { Read-Log $c1 } else { $st }) -match "loading takes 9 s longer") "SB: nobody was slow (the $who)"
            $over = $st.LastIndexOf("phase -> Round over")
            Check (([regex]::Matches($st, "phase -> Round over")).Count -eq $(if ($who -eq "server") { 2 } else { 1 })) "SB: not every round was played (slow $who)"
            if ($over -gt 0) { Check ($st.Substring(0, $over) -notmatch "(Slow|Fast) left") "SB: somebody was dropped while a map was loading (slow $who)" }
        }
        Wait-All @($s, $c1, $c2) 110 $tail
        . $tail
    }
}
if (Want "UP") {
    $port = 34000 + (Get-Random -Maximum 400)
    $dir = Join-Path $logs "update"
    if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }
    foreach ($d in @("good", "bad")) { New-Item -ItemType Directory -Force (Join-Path $dir $d) | Out-Null }
    # The "new version" is a small Windows program (it does nothing here) made 12 MB long.
    $new = Join-Path $dir "new.exe"
    $bytes = New-Object byte[] 12000000
    (New-Object Random 7).NextBytes($bytes)
    $small = [IO.File]::ReadAllBytes("$env:WINDIR\System32\where.exe")
    [Array]::Copy($small, $bytes, $small.Length)
    [IO.File]::WriteAllBytes($new, $bytes)
    foreach ($d in @("good", "bad")) { Set-Content (Join-Path $dir "$d\PropHunt.exe") "the old program" }
    $servers = @()
    foreach ($s in @(@("UP_server", $port, "--cut=5000000"), @("UP_server_bad", ($port + 500), "--wrong"))) {
        $log = Join-Path $logs "$($s[0]).log"
        $servers += Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/release_server.gd", "--",
            "--port=$($s[1])", "--file=$new", "--version=9.9.9", $s[2], "--quit-after=45") -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    }
    Start-Sleep -Seconds 4
    $g = Start-Godot "UP_good" @("--name=Ann", "--no-lan", "--update-url=http://127.0.0.1:$port/latest",
        "--update-exe=$(Join-Path $dir 'good\PropHunt.exe')", "--update-go", "--quit-after=32")
    $b = Start-Godot "UP_bad" @("--name=Bo", "--no-lan", "--update-url=http://127.0.0.1:$($port + 500)/latest",
        "--update-exe=$(Join-Path $dir 'bad\PropHunt.exe')", "--update-go", "--quit-after=14")
    Wait-All @($g, $b) 45
    # what the new program does first: clear the old one away
    $n = Start-Godot "UP_after" @("--name=Ann", "--no-lan", "--update-url=http://127.0.0.1:1/latest",
        "--update-exe=$(Join-Path $dir 'good\PropHunt.exe')", "--updated=9.9.9", "--quit-after=5")
    Wait-All @($n) 20
    foreach ($p in $servers) { if (-not $p.HasExited) { $p.Kill() } }
    Show @($g, $b, $n)
    $gt = Read-Log $g
    $bt = Read-Log $b
    foreach ($r in @($g, $b, $n)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error|ERROR:") "UP: $($r.Name) log has errors" }
    Check (([regex]::Matches($gt, "connection broke at")).Count -eq 2) "UP: the download did not break off twice"
    Check ($gt -match "9.9.9 is here and it is the right file") "UP: the file was not checked"
    Check ($gt -match "swapped, starting 9.9.9") "UP: the programs did not change places"
    Check ((Get-FileHash (Join-Path $dir "good\PropHunt.exe")).Hash -eq (Get-FileHash $new).Hash) "UP: the new program is not where the old one was"
    Check (-not (Test-Path (Join-Path $dir "good\PropHunt.old.exe"))) "UP: the old program was not cleared away"
    Check ($bt -match "wrong file" -and $bt -notmatch "swapped") "UP: a damaged download was not refused"
    Check ((Get-Content (Join-Path $dir "bad\PropHunt.exe") -Raw) -match "the old program") "UP: a damaged download replaced the program"
    Check (@(Get-ChildItem (Join-Path $dir "bad")).Count -eq 1) "UP: a damaged download was left lying about"
    Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
}

# ---------------- Scenario FU: the taunt fuse, the last call, careful mode, breaking out of a freeze
if (Want "FU") {
    $port = 30600 + (Get-Random -Maximum 200)
    $s = Start-Godot "FU_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=4", "--ratio=4", "--map=0",
        "--hide-time=3", "--hunt-time=102", "--auto-taunt=20", "--last-stand=0", "--first-hunter=Hank",
        "--hurt-player=Care,9", "--quit-after=92")
    Start-Sleep -Seconds 2
    $opts = @("--join=127.0.0.1", "--port=$port", "--bot", "--quit-on-disconnect", "--quit-after=95")
    $h = Start-Godot "FU_hunter" (@("--name=Hank", "--bot-hold-fire", "--watch-turn=Care") + $opts)
    $c = Start-Godot "FU_careful" (@("--name=Care", "--bot-careful", "--no-taunt") + $opts)
    $q = Start-Godot "FU_quiet" (@("--name=Sue", "--bot-freeze", "--no-taunt") + $opts)
    $t = Start-Godot "FU_taunter" (@("--name=Tom", "--bot-answer", "--no-taunt") + $opts)
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s, $h, $c, $q, $t)
        $st = Read-Log $s
        $ht = Read-Log $h
        $ct = Read-Log $c
        $first = [regex]::Match($st, "quiet props must taunt in \(s\): (.+)").Groups[1].Value
        $at = @([regex]::Matches($first, " (\d+)") | ForEach-Object { [int]$_.Groups[1].Value })
        Check ($at.Count -eq 3) "FU: not every prop got its moment ($first)"
        for ($i = 1; $i -lt $at.Count; $i++) { Check ($at[$i] - $at[$i - 1] -ge 2) "FU: two quiet props are called out together ($first)" }
        Check ($st -match "Sue auto-taunted \(frozen\)") "FU: a frozen quiet prop was never called out"
        Check ((Read-Log $q) -match "(?s)Sue: my fuse burns.*Sue: my fuse went off") "FU: the quiet prop was not warned first"
        Check ((Read-Log $t) -match "(?s)Tom: my fuse burns.*Tom: my fuse is out") "FU: a taunt of its own did not put the fuse out"
        Check ($ht -notmatch "my fuse") "FU: the hunter was told of a fuse"
        Check (([regex]::Matches($ht, "auto-taunted")).Count -ge 1) "FU: the hunter heard no called-out prop"
        foreach ($r in @($h, $c, $q, $t)) { Check ((Read-Log $r) -match "last call - quiet props") "FU: $($r.Name) was not told of the last call" }
        Check ($ct -match "Care: crept ([\d.]+) m in 3 s") "FU: the careful prop never crept"
        Check ([double][regex]::Match($ct, "Care: crept ([\d.]+) m in 3 s").Groups[1].Value -le 4.0) "FU: a careful prop does not creep"
        $deg = [regex]::Match($ct, "Care: stands at (-?\d+) degrees, frozen true").Groups[1].Value
        Check ($deg -ne "" -and [int]$deg % 15 -eq 0) "FU: the careful prop did not turn in steps while frozen ($deg)"
        Check ($deg -ne "" -and $ht -match "Care stands at $deg degrees") "FU: the hunter sees the careful prop stand another way than $deg degrees"
        Check ($ct -match "(?s)Care: broke out of the freeze with a burst.*Care: speed burst!") "FU: a key did not break the frozen prop out after a hit"
        foreach ($r in @($s, $h, $c, $q, $t)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "FU: $($r.Name) log has errors" }
    }
    Wait-All @($s, $h, $c, $q, $t) 105 $tail
    . $tail
}

# ---------------- Scenario GN: the baked floors still fit the maps
if (Want "GN") {
    $log = Join-Path $logs "GN_nav.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/nav_bake.gd", "--", "--check") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(240000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    Check ((Read-Log @{ Log = $log }) -match "nav check: OK") "GN: a map changed after its floor was baked: run tools/nav_bake.gd (see GN_nav.log)"
    $log = Join-Path $logs "GN_perch.log"
    $p = Start-Process -FilePath $Godot -ArgumentList @("--headless", "--path", $root, "-s", "tools/perch_check.gd", "--") `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $p.WaitForExit(240000) | Out-Null
    if (-not $p.HasExited) { $p.Kill() }
    Check ((Read-Log @{ Log = $log }) -match "perch check: OK") "GN: there is a place where no zombie can get at you (see GN_perch.log)"
}

# One fight with practice bots on a dedicated server: the server first, then the bots.
function Start-Fight([string]$name, [string]$mode, [int]$map, [int]$bots, [int]$quit, [string[]]$more, [string[]]$firstBot = @(), [string[]]$everyBot = @()) {
    $port = 33000 + (Get-Random -Maximum 1900)
    $runs = @(Start-Godot "${name}_server" (@("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=$map", "--mode=$mode",
        "--autostart=$bots", "--ready-time=2", "--quit-after=$quit") + $more))
    Start-Sleep -Seconds 2
    for ($i = 1; $i -le $bots; $i++) {
        $runs += Start-Godot "${name}_bot$i" (@("--join=127.0.0.1", "--port=$port", "--name=Bot_$i", "--practice-bot", "--bot-skill=2",
            "--quit-on-disconnect", "--quit-after=$($quit + 5)") + $(if ($i -eq 1) { $firstBot } else { @() }) + $everyBot)
    }
    return $runs
}

# ---------------- Scenario GM: the shooter modes
if (Want "GM") {
    $a = Start-Fight "GM_tdm" "tdm" 0 4 110 @("--fight-time=45", "--hide-time=4", "--hunt-time=8", "--last-stand=0", "--quit-after-rounds=2", "--admin-password=smokeGM") `
        @("--login=smokeGM", "--over-chat=/mode_prophunt")
    $b = Start-Fight "GM_ffa" "ffa" 5 4 80 @("--fight-time=45", "--quit-after-rounds=1")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($a[0], $b[0])
        $t = Read-Log $a[0]
        $m = [regex]::Match($t, "fight: Team Deathmatch on .+, 4 players \((.+) against (.+)\)")
        Check $m.Success "GM: the Team Deathmatch never started with two sides"
        $red = $m.Groups[1].Value -split ", "
        $blue = $m.Groups[2].Value -split ", "
        Check ($red.Count -eq 2 -and $blue.Count -eq 2) "GM: the sides are not even ($($m.Value))"
        $kills = [regex]::Matches($t, "\[PH\] (Bot \d) shot (Bot \d) \(")
        Check ($kills.Count -ge 3) "GM: only $($kills.Count) kills in 45 s of Team Deathmatch"
        foreach ($k in $kills) {
            Check (($red -contains $k.Groups[1].Value) -ne ($red -contains $k.Groups[2].Value)) "GM: somebody was shot by the own side ($($k.Value))"
        }
        Check ($t -match "fight over: (Red|Blue) wins \d+ to \d+|fight over: .*(draw|even|Nobody)") "GM: the Team Deathmatch had no result"
        Check ($t -match "fight: Bot \d is a (Assault|Rusher|Heavy|Recon|Medic) with the ") "GM: nobody got a class in Team Deathmatch (1.31.0)"
        Check ($t -match "(?s)fight over: .*Round \d+ on .*phase -> Hunting") "GM: no round of prop hunt after /mode prophunt"
        $f = Read-Log $b[0]
        Check ([regex]::Matches($f, "\[PH\] Bot \d shot Bot \d \(").Count -ge 4) "GM: hardly any kills in 45 s of Free for All"
        Check ($f -match "fight over: .+") "GM: the Free for All had no result"
        foreach ($r in ($a + $b)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "GM: $($r.Name) had script errors" }
    }
    Wait-All ($a + $b) 120 $tail
    . $tail
    $a = Start-Fight "GM_room" "room" 3 4 100 @("--fight-time=70", "--quit-after-rounds=1")
    $b = Start-Fight "GM_bomb" "bomb" 0 4 330 @("--fight-time=45", "--goal=2", "--quit-after-rounds=1")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($a[0], $b[0])
        $t = Read-Log $a[0]
        Check ([regex]::Matches($t, "hold the room: ").Count -ge 2) "GM: the room never moved on"
        Check ($t -match "fight over: (Red|Blue) wins [1-9]\d* to \d+") "GM: nobody scored in Hold the Room"
        $t = Read-Log $b[0]
        Check ($t -match "bomb: Bot \d plants it in the ") "GM: nobody ever planted the bomb"
        Check ($t -match "bomb: (Red|Blue) wins round 2 ") "GM: no second round of Bomb"
        Check ($t -match "fight over: (Red|Blue) wins 2 to [01]") "GM: the Bomb fight had no winner"
        foreach ($r in ($a + $b)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "GM: $($r.Name) had script errors" }
    }
    Wait-All ($a + $b) 340 $tail
    . $tail
}

# ---------------- Scenario ST: score streaks (1.34.0) - bots earn and call in all seven in Team Deathmatch; none in Bomb
if (Want "ST") {
    $a = Start-Fight "ST_tdm" "tdm" 0 4 110 @("--fight-time=80", "--quit-after-rounds=1", "--streak-cheap") @() @("--streak-picks=2,5,6") # (every bot: one alone may not live long enough)
    $b = Start-Fight "ST_ffa" "ffa" 3 3 90 @("--fight-time=60", "--quit-after-rounds=1", "--streak-cheap") @() @("--streak-picks=1,5,6")
    $c = Start-Fight "ST_bomb" "bomb" 0 2 60 @("--fight-time=40", "--goal=1", "--quit-after-rounds=1", "--streak-cheap")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($a[0], $b[0], $c[0])
        $t = Read-Log $a[0]
        Check ($t -match "streaks: on") "ST: the streaks were not on in Team Deathmatch"
        Check ($t -match "streaks: Bot \d earned ") "ST: nobody earned a streak"
        foreach ($n in @("Recon Sweep", "Seeker Drone", "Sentry Gun", "Supply Drop", "Sky Rocket", "Mortar Strike")) {
            Check ($t -match "streaks: Bot \d called in $n") "ST: nobody called in a $n in Team Deathmatch"
        }
        $f = Read-Log $b[0]
        Check ($f -match "streaks: Bot \d called in Jammer") "ST: nobody called in a Jammer in Free for All"
        Check ($f -match "fight over: .+") "ST: the Free for All had no result"
        Check ((Read-Log $c[0]) -notmatch "streaks: ") "ST: streaks turned up in Bomb"
        foreach ($r in ($a + $b + $c)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "ST: $($r.Name) had script errors" }
    }
    Wait-All ($a + $b + $c) 130 $tail
    . $tail
    # 1.35.0: the five new ones (after the first three, so no more run at once)
    $d = Start-Fight "ST_new_tdm" "tdm" 0 4 110 @("--fight-time=80", "--quit-after-rounds=1", "--streak-cheap") @() @("--streak-picks=7,9,11")
    $e = Start-Fight "ST_new_ffa" "ffa" 3 3 90 @("--fight-time=60", "--quit-after-rounds=1", "--streak-cheap") @() @("--streak-picks=8,9,10")
    $tail2 = {
        Show @($d[0], $e[0])
        $t = Read-Log $d[0]
        foreach ($n in @("Smoke Screen", "Gun Run", "Guard Dogs")) {
            Check ($t -match "streaks: Bot \d called in $n") "ST: nobody called in a $n in Team Deathmatch"
        }
        $f = Read-Log $e[0]
        foreach ($n in @("Shield Drone", "EMP")) {
            Check ($f -match "streaks: Bot \d called in $n") "ST: nobody called in a $n in Free for All"
        }
        Check ($f -match "streaks: Bot \d's EMP went off") "ST: no EMP went off in Free for All"
        Check ($f -match "fight over: .+") "ST: the second Free for All had no result"
        foreach ($r in ($d + $e)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "ST: $($r.Name) had script errors" }
    }
    Wait-All ($d + $e) 130 $tail2
    . $tail2
}

# ---------------- Scenario MR: rules of their own for every mode (MatchRules)
if (Want "MR") {
    $a = Start-Fight "MR_tdm" "tdm" 0 4 90 @("--quit-after-rounds=1", "--rules=tdm/goal=5,tdm/health=200,tdm/friendly=1,tdm/guns=5,tdm/speed=9999")
    Wait-All $a 100
    $b = Start-Fight "MR_zombies" "zombies" 5 2 120 @("--quit-after-rounds=1", "--rules=zombies/start=2,zombies/last=1,zombies/level=0,zombies/cash=5000,zombies/doors=1")
    Wait-All $b 130
    # the first one in may change them, with sense; the second one may not
    $port = 33000 + (Get-Random -Maximum 1900)
    $c = @(Start-Godot "MR_server" @("--dedicated", "--no-lan", "--name=Server", "--port=$port", "--map=0", "--mode=tdm", "--autostart=9", "--quit-after=32"))
    Start-Sleep -Seconds 2
    $c += Start-Godot "MR_first" @("--join=127.0.0.1", "--port=$port", "--name=First", "--bot", "--bot-chat=/rule_health_9999|/rule_respawn_5|/rules", "--quit-on-disconnect", "--quit-after=20")
    Start-Sleep -Seconds 4
    $c += Start-Godot "MR_second" @("--join=127.0.0.1", "--port=$port", "--name=Second", "--bot", "--bot-chat=/rule_health_150|/rules", "--quit-on-disconnect", "--quit-after=20")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($a[0], $b[0], $c[0])
        $t = Read-Log $a[0]
        Check ($t -match "rules: .*Health: 200") "MR: the Team Deathmatch did not take its own rules"
        Check ($t -notmatch "9999") "MR: a speed of 9999 % was let through"
        Check ($t -match "fight over: (Red|Blue) wins 5 to \d") "MR: the first team to 5 did not win"
        $t = Read-Log $b[0]
        Check ($t -match "horde: wave 2, ") "MR: the Zombies did not start with wave 2"
        Check ($t -match "fight over: ") "MR: a game of one wave never ended"
        $t = Read-Log $c[0]
        Check ($t -match "First set tdm/health to 300") "MR: the first player could not change a rule, or 9999 was not cut to 300"
        Check ($t -notmatch "Second set ") "MR: the second player could change a rule"
        Check ((Read-Log $c[2]) -match "Team Deathmatch: .*Health: 300") "MR: the second player was not told the rules"
        foreach ($r in ($a + $b + $c)) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error|no rule ") "MR: $($r.Name) had script errors or asked for a rule that does not exist" }
    }
    Wait-All $c 50 $tail
    . $tail
}

# ---------------- Scenario ZO: Zombies
if (Want "ZO") {
    $a = Start-Fight "ZO_first" "zombies" 5 2 150 @("--cash=3000")
    Start-Sleep -Seconds 30
    $port = [regex]::Match((Read-Log $a[0]), "port (\d+)").Groups[1].Value
    $late = Start-Godot "ZO_late" @("--join=127.0.0.1", "--port=$port", "--name=Late", "--practice-bot", "--bot-skill=1", "--quit-on-disconnect", "--quit-after=115")
    $b = Start-Fight "ZO_boss" "zombies" 2 2 130 @("--wave=5", "--quit-after-rounds=1")
    # alone, on top of a rack nobody can walk to: they jump up there, one goes down, gets up alone once, and then it is over
    $c = Start-Fight "ZO_rack" "zombies" 0 1 110 @("--wave=4", "--doors=255", "--start-at=-5.3,2.6,-17.3", "--quit-after-rounds=1") @("--bot-stands")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($a[0], $b[0], $c[0])
        $t = Read-Log $a[0]
        Check ($t -match "horde: wave 1 is over") "ZO: wave 1 was never beaten"
        Check ($t -match "horde: wave 2, \d+ of them, 135 health") "ZO: wave 2 never came, or not stronger"
        Check ($t -match "horde: Bot \d buys |opens the way to") "ZO: 3000 points and nobody bought a thing"
        Check ($t -match "horde: Late comes in") "ZO: nobody could join in the middle"
        $t = Read-Log $b[0]
        Check ($t -match "horde: wave 5, \d+ of them and a big one") "ZO: the big one did not come in wave 5"
        Check ($t -match "goes down in wave 5") "ZO: two bots with pistols survived wave 5 unhurt"
        Check ($t -match "fight over: ") "ZO: the game did not end with everybody down"
        $t = Read-Log $c[0]
        Check ($t -match "(?s)Bot 1 goes down.*Bot 1 is up again \(alone\)") "ZO: nothing got up onto the rack, or somebody alone did not get up by themselves"
        Check ($t -match "(?s)is up again.*goes down.*fight over: ") "ZO: going down a second time did not end a game played alone"
        # all six drinks and the ray gun: a Ginger Boom goes off in a crowd, and the double bullets and small blasts do their work
    }
    Wait-All ($a + $b + $c + @($late)) 160 $tail
    . $tail
    $d = Start-Fight "ZO_drinks" "zombies" 3 2 110 @("--wave=6", "--perks=63", "--gun=raygun", "--quit-after-rounds=1")
    # the Gun Forge (1.31.0): a bot with every drink and points to spare gives it its gun, waits and takes it back forged
    $e = Start-Fight "ZO_forge" "zombies" 1 1 100 @("--wave=2", "--perks=63", "--gun=raygun", "--cash=9000", "--doors=255")
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($d[0], $e[0])
        $t = Read-Log $d[0]
        Check ($t -match "slides into them and goes off") "ZO: with a Ginger Boom nobody ever went off"
        Check ($t -match "horde: wave 6 is over") "ZO: six drinks and two ray guns did not beat wave 6"
        Check ((Read-Log $e[0]) -match "horde: Bot.1 takes the \w[\w ]+ out of the forge") "ZO: the bot never took its gun out of the forge"
        foreach ($r in ($a + $b + $c + $d + $e + @($late))) { Check ((Read-Log $r) -notmatch "SCRIPT ERROR|Parse Error") "ZO: $($r.Name) had script errors" }
    }
    Wait-All ($d + $e) 120 $tail
    . $tail
}

# ---------------- Scenario D (optional): dedicated server performance with 12 bots
if ($want -contains "D" -and (Want "D")) {
    $port = 29000 + (Get-Random -Maximum 200)
    $runs = @()
    $s = Start-Godot "D_server" @("--dedicated", "--name=Server", "--port=$port", "--autostart=12",
        "--map=$Map", "--hide-time=5", "--hunt-time=20", "--rounds=2", "--last-stand=0", "--perf-log",
        "--quit-after=110")
    $runs += $s
    Start-Sleep -Seconds 2
    for ($i = 1; $i -le 12; $i++) {
        $runs += Start-Godot "D_client$i" @("--join=127.0.0.1", "--name=Bot$i", "--bot",
            "--quit-on-disconnect", "--quit-after=100", "--port=$port")
        Start-Sleep -Milliseconds 120
    }
    $tail = { # (the checks: Wait-All ends the wait once they all pass, then they run for real)
        Show @($s)
        $st = Read-Log $s
        Check ($st -match "perf:") "D: the server never logged a perf sample"
        Check ($st -match "Round 1 on") "D: round 1 never started"
        Check ($st -match "Round 2 on") "D: round 2 never started"
        $procs = [regex]::Matches($st, "proc=([\d.]+)ms") | ForEach-Object { [double]$_.Groups[1].Value }
        if ($procs.Count -gt 0) {
            $worst = ($procs | Measure-Object -Maximum).Maximum
            Write-Host "D: worst server process frame time: $worst ms"
            Check ($worst -le 16.0) "D: process frame time $worst ms is over 16 ms"
        } else {
            Check $false "D: no proc= values in the perf log"
        }
    }
    Wait-All $runs 130 $tail
    . $tail
}

Stop-Clock
$total = ($times.Values | Measure-Object -Sum).Sum
Write-Host ("Times ({0} s in all, {1} waits ended early): {2}" -f $total, $earlyEnds, (($times.GetEnumerator() | ForEach-Object { "$($_.Key) $($_.Value)" }) -join ", "))
if ($fail.Count -gt 0) { Write-Host "SMOKE TEST FAILED:`n - $($fail -join "`n - ")"; exit 1 }
Write-Host "SMOKE TEST PASSED"
exit 0
