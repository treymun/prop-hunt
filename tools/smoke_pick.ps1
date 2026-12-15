# Which smoke scenarios a change needs (1.31.1). Takes the files changed since -Base (default origin/master, what was last pushed)
# plus the ones not committed yet, and prints the scenarios they touch as a list for smoke_test.ps1 -Only (or "ALL").
# Between releases run only those; the whole smoke test still runs before every release (docs/checks.md).
#   powershell -ExecutionPolicy Bypass -File tools/smoke_pick.ps1 [-Base REF] [-Why]     -Why: which file asked for what
#   (smoke_test.ps1 -Changed REF does this by itself in a git checkout)
param(
    [string]$Base = "origin/master",
    [switch]$Why
)
$root = Split-Path -Parent $PSScriptRoot

# A file that no rule names runs the core: a short round on a listen host, a dedicated server with three clients and a map
# change, the Last Stand, a match with its summary, and the shooter modes.
$core = "A,B,C,M,GM"
# First match per rule list; a file may match several rules (all of them count). "" = needs no scenario.
$rules = @(
    @('\.(md|txt|py|blend|psd)$|^docs/|^tools/blender/|^tools/flavor/|^\.gitignore$|^\.gitattributes$|^opencode\.json$', ''),
    @('^tools/(build\.ps1|smoke_pick\.ps1)$|^export_presets\.cfg$|^server/', ''), # (tools/build.ps1 and server/deploy.sh test those)
    @('^tools/smoke_test\.ps1$', 'ALL'),
    @('^project\.godot$|^scripts/(game|player|hud|ph|settings|props)\.gd$', $core),
    @('^scripts/(updater|update_card|data_packs|pack_screen)\.gd$|^tools/release_server\.gd$', 'UP,MN'),
    @('^scripts/(main|menu_scene|how_to_play|locker|ui_theme)\.gd$|^assets/(fonts|art)/', 'MN,A,F,N,U,UP'),
    @('^scripts/net\.gd$', 'A,B,V,R,U,N,F,P,KV,LB,SB,SK'),
    @('^scripts/net_peer\.gd$', 'B,SK,SF,SB'),
    @('^scripts/(match_host|house_rules|round_rules|lobby_board|lobby_desk|ballot_card|warm_up)\.gd$', 'A,P,V,KV,LB,RU,MR'),
    @('^scripts/(map|map_[a-z_]+|scenery|foliage|materials|wall_looks|mirrors|room_fight|flavor_[a-z]+)\.gd$|^assets/(maps|surfaces|nav)/', 'MC,O,GN,H,I,J,K,A,B'),
    @('^scripts/(prop_[a-z]+|pick_[a-z]+|break_[a-z]+|tumble|hit_shape|hit_grids|ragdoll)\.gd$|^assets/(props|breaks|hit_grids)', 'HB,PK,FF,Y,A'),
    @('^scripts/(bot_brain|bot_launcher)\.gd$', 'A,B,C,S,LS,T,G'),
    @('^scripts/(last_stand|duel_hud|sniped_film|scope_glint)\.gd$', 'C,L,S,LS,DU'),
    @('^scripts/(taunt_clock|taunt_wheel|fuse_strip|tips|mischief|heard_marks)\.gd$', 'X,FU,MI,T'),
    @('^scripts/(spectator|watch_tag|match_watch|moment_cards|round_moments|play_of_round)\.gd$', 'E,R,RL,IN,DU'),
    @('^scripts/(hunter_kit|kit_board|grenade|grenade_look)\.gd$', 'KT,C,G'),
    @('^scripts/(weapons|view_gun|view_arms|reticle|gun_fx|hand_poses|hunter_body|arsenal|gunner|loadouts|gun_book)\.gd$|^scripts/guns/|^assets/(guns|fps|arms|hunters)/', 'G,RL,C,Z,GM,ZO,X'),
    @('^scripts/maps/', 'A,B,H,I,J,MC,GN'),
    @('^scripts/(firefight|fight_brain|fight_hud|bomb_fight|buy_menu|buy_menu_hud|match_rules)\.gd$', 'GM,MR'),
    @('^scripts/(horde[a-z_]*|perks|zombie_body|machine_fx|nav_book)\.gd$|^assets/zombies/', 'ZO'),
    @('^scripts/lag_comp\.gd$', 'Z,Q'),
    @('^scripts/voice_(chat|hud)\.gd$', 'VO'),
    @('^scripts/(progress|xp_bar|level_badge|level_card|hats|job_card)\.gd$|^assets/hats/', 'IN,RU,M'),
    @('^scripts/(sfx|fx|fx_bits)\.gd$|^assets/sfx/', 'A,X'),
    @('^scripts/weather|^scripts/map_weather\.gd$', 'W')
)

$files = @(git -C $root diff --name-only $Base 2>$null) + @(git -C $root ls-files --others --exclude-standard 2>$null)
$files = @($files | Where-Object { $_ -and $_ -notmatch '^docs/REVIEW\.md$|^tools/_tmp/' } | ForEach-Object { $_ -replace '\.(uid|import)$', '' } | Sort-Object -Unique)
$smoke = Get-Content (Join-Path $PSScriptRoot "smoke_test.ps1") -Raw
$blocks = [regex]::Split($smoke, "(?m)^# -{5,} Scenario ")
$picked = [ordered]@{}
foreach ($f in $files) {
    $hit = $false
    $got = @()
    foreach ($r in $rules) {
        if ($f -match $r[0]) {
            $hit = $true
            if ($r[1] -ne "") { $got += $r[1].Split(",") }
        }
    }
    # a tool that a scenario runs: that scenario
    if ($f -match '^tools/([a-z_]+)\.gd$') {
        $tool = $Matches[1] + ".gd"
        foreach ($b in $blocks[1..($blocks.Count - 1)]) { if ($b.Contains($tool)) { $hit = $true; $got += ($b -split '[:\s]', 2)[0] } }
    }
    if (-not $hit) { $got = $core.Split(",") }
    foreach ($g in $got) { if ($g -ne "") { $picked[$g] = $true } }
    if ($Why) { Write-Host ("{0,-44} {1}" -f $f, ((($got | Sort-Object -Unique) -join ",") -replace '^$', '(nothing)')) }
}
if ($picked.Contains("ALL")) { "ALL" } else { ($picked.Keys | Where-Object { $_ -ne "D" }) -join "," }
