# The official server
Part of the project guide: start at [AGENTS.md](../AGENTS.md). Moved here from AGENTS.md in 1.31.2, as it was.

## Hosted server (the owner's VPS)
Players can always host and join each other from the menu (default UDP 24565; the host forwards that
port on their router, or plays on one LAN). The owner also rents a Linux VPS that can run an always-on
dedicated server. Its address, SSH key and admin password live only on the owner's PC
(`~/PropHuntServer/README.txt` and `admin-password.txt`, outside the repo). Never put them in the repo.
- Files: `server/deploy.sh` (run on the PC), `server/setup.sh` (runs on the server as root),
  `server/prophunt.service` (systemd, starts on boot, `Restart=always`), export preset "Linux Server"
  -> `builds/linux-server/prophunt_server.x86_64` (full export, run with `--headless`).
- **The Official server button** (main menu, 1.16.0) joins `PH.OFFICIAL_SERVER_ADDRESS` /
  `OFFICIAL_SERVER_PORT` with one press. If the server moves, change those constants at the top of
  `scripts/ph.gd` (and the ports in `server/prophunt.service`; smoke F fails if they disagree), bump the
  version, export and redeploy. The menu asks `OFFICIAL_STATUS_PORT` every 3 s (a padded UDP query; the
  reply is never bigger, and is rate limited per address), and shows online / not answering / version
  mismatch under the button. A failed or lost official join tells the player it may be restarting.
- Server flags: `--dedicated --port=47197 --status-port=47198 --no-lan --autostart=2`, no `--allow-bots`
  (so `/bots` is refused). The admin password comes from `PROPHUNT_ADMIN_PASSWORD` in the root-only
  `/etc/prophunt/admin.env`, not the command line. UDP 47197 (game) and 47198 (status) are used
  because the provider's panel firewall already passes 47197-47199/udp; the server's own ufw already
  allows 47197:47198/udp.
- **Redeploy after each release** (after the version bump, smoke suite and commit), from the repo in
  Git Bash: `bash server/deploy.sh root@<server address>`. It exports the Linux build, uploads it with
  the service and setup script, sends the password through ssh stdin, keeps the previous binary as
  `prophunt_server.previous.x86_64`, and restarts the service. Clients must run the same version
  (exact match), so redeploy whenever the Desktop build changes.
- Check after a deploy: `ssh ... "journalctl -u prophunt -n 30"` shows "dedicated server on port 47197",
  "admin login: on" and "built map"; then join from the PC: `godot --path . -- --join=<address>
  --port=47197 --name=Probe` (add `--bot --login=<pw> --bot-chat=/map_2` to test an admin map change;
  in Git Bash set `MSYS_NO_PATHCONV=1` or `/map_2` is turned into a Windows path).
- Sizing: up to 1.16.0 the server cached every map's prop models after its first build (about 450 MB
  with one map, levelling off near 1.4 GB after all six), and the 4th map change hit the 1.4 GB
  `MemoryMax` and was killed. Since 1.17.0 a dedicated server frees the old map at once and drops prop
  models the next map does not use (`PropLibrary.begin_model_usage` / `end_model_usage`; players never
  see a difference - only the server's cache is trimmed, clients keep theirs). Measured on this PC: about
  0.6-1.0 GB settled per map (House heaviest), 1.02 GB peak during a switch. Map builds take longer the
  first time a map comes back (models are loaded again). On the VPS (18 map changes, 2026-12-11): no
  kill; the process holds ~1.0 GB with a 1.26 GB peak, plus ~320 MB of file cache the kernel reclaims at
  the 1400 MiB `MemoryMax`. Headroom is thin (~140 MB).
  More RAM (4 GB, 2 vCores) is still the comfortable size. Do not shrink visuals to fit: the owner chose
  quality over a smaller server.
- **Sized by the box (1.31.1):** the VPS stays at 1.8 GB for now (owner, 2026-12-15); if it ever grows, nothing needs
  changing: `prophunt.service` has
  `MemoryMax=75%` (1.4 GB on the 1.8 GB box, about 2.9 GB on the 4 GB one) and passes `--keep-models-from=3000`:
  a server with at least 3000 MB of memory keeps every map's prop models (logged at the first map: "N MB of
  memory, keeping every map's prop models"), a smaller one trims per map as above. Measured on this PC
  (`--map-cycle`, 14 changes): keeping them all levels off at ~610 MB static, 800 MB peak, against ~360-500 MB /
  560 MB trimmed, and makes map changes only ~5% quicker: the map build itself is the slow part, not the models.
- **A failed socket (1.25.0):** Godot's own `ENetMultiplayerPeer` closes for good after one failed send or
  receive, and everybody is thrown out. `net_peer.gd` (`NetPeer`) takes its place for hosts, servers and
  clients: same messages on the wire, but a failed send is logged ("a send or receive failed ... carrying on")
  and the game goes on; it gives up only after `GIVE_UP` (10 s) of nothing but failures. Never go back to
  `ENetMultiplayerPeer`, and read pings and links from `NetPeer.ping/link`. It also delivers what came in
  before a disconnect and lets the last messages out, so a refused player sees the reason. Smoke SF
  (`--fail-socket=S`, a server that fails some sends), V (the reason), SK (`--drop-socket`: a truly lost socket;
  `main._reopen_server` starts the game again on the same port, or exits with code 1 so systemd does).
- The same box used to run the Crazy Legs lobby (`clmr-lobbies`, /opt/clmr, also UDP 47197). setup.sh
  disables it and never removes it. To switch back: `systemctl disable --now prophunt && systemctl
  enable --now clmr-lobbies` (only one can hold the port).
