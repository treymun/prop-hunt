# Work log

Agents append one short entry per finished (or abandoned) roadmap item, newest at the bottom:
`## <date time> - <item>` then what changed, how it was checked, and anything left to do.

## 2026-12-08 - Base game (Claude)
Two maps (Warehouse Block, Office), 23 props, chat + host commands, dedicated server, spectating,
taunts + auto-taunt, round recap, view gun. Smoke test A + B pass. Starting point for autonomous work.

## 2026-12-08 - Last Stand (Claude)
Owner's idea: the last prop gets a sniper rifle and can fight the hunters. Synced `armed` flag,
first-person rifle + zoom, rifle visible on the prop to others, sniper hit rules on the server,
alarm sound + notices, clock tops up to 45 s. New smoke scenario C covers it. Also fixed the roster
broadcast when several players leave at once. Roadmap rewritten into 5 phases (50 open items).

## 2026-12-08 - Detailed guns + scope (Claude)
New `weapons.gd`: detailed AK-47 for hunters (automatic fire, rebalanced to 10 dmg / 0.12 s) and a
detailed sniper for Last Stand, both with metal/wood/polymer materials and muzzle markers. Real scope
overlay (shader), smooth zoom, slower scoped aim, muzzle flashes, recoil, view bob, new sounds.
`tools/gun_preview.gd` renders guns for checking. Smoke C now ends by round (`--quit-after-rounds`).
