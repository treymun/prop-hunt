#!/usr/bin/env bash
# Runs ON the server as root (deploy.sh sends it with the files in /tmp/prophunt). Safe to run again.
# Installs the Prop Hunt dedicated server as the systemd service "prophunt" on UDP 47197 (status queries on 47198).
# The Crazy Legs lobby (clmr-lobbies) used the same port: it is stopped and disabled here, never
# removed (its files in /opt/clmr and its unit file stay; see AGENTS.md "Hosted server").
set -euo pipefail
src=/tmp/prophunt

# Crazy Legs off (kept installed). Its certbot renewal hook restarted it unconditionally, which
# would bring it back on the next certificate renewal: make the restart depend on it being enabled.
if systemctl list-unit-files clmr-lobbies.service >/dev/null 2>&1; then
	systemctl disable --now clmr-lobbies >/dev/null 2>&1 || true
fi
hook=/etc/letsencrypt/renewal-hooks/deploy/restart-clmr.sh
if [ -f "$hook" ] && grep -q '|| systemctl restart clmr-lobbies$' "$hook"; then
	[ -f /root/restart-clmr.sh.orig ] || cp -p "$hook" /root/restart-clmr.sh.orig
	sed -i 's/|| systemctl restart clmr-lobbies$/|| { systemctl is-enabled --quiet clmr-lobbies \&\& systemctl restart clmr-lobbies; } || true/' "$hook"
fi

id prophunt >/dev/null 2>&1 || useradd --system --home-dir /opt/prophunt --shell /usr/sbin/nologin prophunt
mkdir -p /opt/prophunt
if [ -f /opt/prophunt/prophunt_server.x86_64 ]; then
	cp -p /opt/prophunt/prophunt_server.x86_64 /opt/prophunt/prophunt_server.previous.x86_64 # one step back
fi
install -m 755 "$src/prophunt_server.x86_64" /opt/prophunt/prophunt_server.x86_64.new
mv -f /opt/prophunt/prophunt_server.x86_64.new /opt/prophunt/prophunt_server.x86_64
chown -R prophunt:prophunt /opt/prophunt

# Admin password: only when deploy.sh sent one (root-only file; the game reads it from the env).
install -d -m 700 /etc/prophunt
if [ -f "$src/admin.env" ]; then
	install -m 600 -o root -g root "$src/admin.env" /etc/prophunt/admin.env
	rm -f "$src/admin.env"
fi

install -m 644 "$src/prophunt.service" /etc/systemd/system/prophunt.service
systemctl daemon-reload
systemctl enable prophunt >/dev/null

# Firewall: the game needs UDP 47197 (play) and 47198 (the menu's online check). Nothing new is opened
# if a rule already covers them (47197:47198/udp is there from Crazy Legs); the Crazy Legs rules are
# left as they were so it can come back.
if command -v ufw >/dev/null; then
	for p in 47197 47198; do
		ufw status | grep -qE "^($p|47197:47198)/udp " || ufw allow $p/udp >/dev/null
	done
fi

systemctl restart prophunt
sleep 6
systemctl --no-pager --lines=12 status prophunt
