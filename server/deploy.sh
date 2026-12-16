#!/usr/bin/env bash
# From the owner's PC (Git Bash), in the repo: builds the Linux server and installs or updates it.
# The address and the admin password are never in the repo:
#   bash server/deploy.sh root@<server address> [--no-build]
# KEY (default ~/.ssh/clmr_oracle) is the SSH key; SECRETS (default ~/PropHuntServer) is the folder
# holding admin-password.txt. Without that file the server keeps the password it already has.
set -euo pipefail
host=${1:?usage: bash server/deploy.sh root@<server address> [--no-build]}
here=$(cd "$(dirname "$0")" && pwd)
godot=${GODOT:-/c/Users/treym/OneDrive/Desktop/Tools/Godot_v4.7.2-stable_win64_console.exe}
key=${KEY:-$HOME/.ssh/clmr_oracle}
secrets=${SECRETS:-$HOME/PropHuntServer}
bin="$here/../builds/linux-server/prophunt_server.x86_64"
if [ "${2:-}" != "--no-build" ]; then
	# Map mistakes (blocked doorways, floating props, unreachable rooms) stop the deploy (1.21.0).
	checked=$("$godot" --headless --path "$here/.." -s tools/map_check.gd 2>&1) || true
	if ! grep -q "map check: OK (13 maps" <<<"$checked" || grep -q "SCRIPT ERROR" <<<"$checked"; then
		grep -E "map check:|SCRIPT ERROR" <<<"$checked" || true
		echo "DEPLOY STOPPED: the map checker did not pass." >&2
		exit 1
	fi
	mkdir -p "$(dirname "$bin")"
	"$godot" --headless --path "$here/.." --export-release "Linux Server" "$bin" >/dev/null
fi
ssh -i "$key" "$host" "rm -rf /tmp/prophunt && mkdir -m 700 /tmp/prophunt"
scp -C -i "$key" -q "$bin" "$here/prophunt.service" "$here/setup.sh" "$host:/tmp/prophunt/"
if [ -f "$secrets/admin-password.txt" ]; then
	# Sent through ssh's stdin, so the password never appears in a command line.
	printf 'PROPHUNT_ADMIN_PASSWORD=%s\n' "$(tr -d '\r\n' < "$secrets/admin-password.txt")" |
		ssh -i "$key" "$host" "umask 077 && cat > /tmp/prophunt/admin.env"
fi
ssh -i "$key" "$host" "bash /tmp/prophunt/setup.sh"
