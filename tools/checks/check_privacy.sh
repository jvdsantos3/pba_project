#!/usr/bin/env bash
# RECON-05 AC1-3. usage: check_privacy.sh [analytics|discord|network|all]
source "$(dirname "$0")/env.sh"
cd "$PROJECT_DIR" || exit 2
analytics() {
  local bad=0
  # analytics URLs and the personal endpoint/key; identifiers such as MIXPANEL_ONLY are not endpoints
  grep -rniE 'mixpanel\.com|ts\.net|jetson-xavier|dpk_' scripts data addons project.godot 2>/dev/null | head -5 | grep . && bad=1
  [ "$(tr -d ' \t\r\n' < data/analytics.json)" = "{}" ] || { echo "  data/analytics.json is not {}"; bad=1; }
  grep -q 'if true:' scripts/analytics.gd || { echo "  analytics.gd is not locked off"; bad=1; }
  grep -q 'return # PBA_PRIVACY' addons/duckpanel/duckpanel.gd || { echo "  duckpanel not locked off"; bad=1; }
  [ $bad -eq 0 ] && echo "PASS analytics: no Mixpanel or personal endpoint; analytics and Duckpanel locked off" || { echo "FAIL analytics"; return 1; }
}
discord() {
  local out; out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/network_harness.tscn 2>&1)"
  [ ! -e addons/discord-rpc-gd ] && grep -q 'set_process(false) # PBA_PRIVACY' scripts/discord_presence.gd && ! ls addons/*/*.gdextension 2>/dev/null | grep -qi discord \
    && echo "$out" | grep -q '^discord ok: DiscordPresence is not processing' \
    && echo "PASS discord: addon removed, discord_presence.gd offline and idle at runtime" || { echo "FAIL discord"; echo "$out" | grep -i discord; return 1; }
}
network() {
  local bad=0
  grep -q 'const TRADE_ONLY_KIND: = "trade"' scripts/net/net.gd || bad=1
  [ "$(grep -c 'if kind_ != TRADE_ONLY_KIND:' scripts/net/net.gd)" -eq 2 ] || bad=1
  grep -q '"id": "battle", "label": "BATTLE", "disabled": true' scripts/ui/cable_club/cable_club_panel.gd || bad=1
  grep -q 'return {} # PBA_PRIVACY' scripts/challenges/battle_tower.gd || bad=1
  grep -q 'return {} # PBA_PRIVACY' scripts/challenges/daily_tower.gd || bad=1
  [ "$(grep -c 'PBA_PRIVACY' scripts/challenges/daily_upload.gd)" -eq 3 ] || bad=1
  grep -q '"error": "offline"' scripts/gift/gift_server.gd || bad=1
  grep -q '"_status": 0} # PBA_PRIVACY' scripts/league/league_net.gd || bad=1
  # no new HTTP/WebRTC users outside the allowed files
  local users; users="$(grep -rlE 'HTTPRequest|WebRTCPeerConnection|HTTPClient|StreamPeerTCP|WebSocketPeer' scripts | sort | tr '\n' ' ')"
  for u in $users; do case "$u" in scripts/net/*|scripts/gift/gift_server.gd|scripts/league/league_net.gd|scripts/challenges/*|scripts/analytics.gd) ;; *) echo "  unexpected network user: $u"; bad=1;; esac; done
  # behaviour: non-trade kinds are refused and the offline services answer without a connection
  local out; out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/network_harness.tscn 2>&1)"
  echo "$out" | grep -q '^net ok: host/join refuse 4 non-trade kinds' || { echo "  harness: net refusal not confirmed"; bad=1; }
  echo "$out" | grep -q '^offline ok: tower, daily upload, gift, league' || { echo "  harness: offline services not confirmed"; bad=1; }
  [ $bad -eq 0 ] && echo "PASS network: trade-only net.gd; tower, daily upload, gift and league offline (markers and behaviour)" || { echo "FAIL network"; return 1; }
}
case "${1:-all}" in
  analytics|discord|network) "$1" ;;
  all) f=0; analytics || f=1; discord || f=1; network || f=1; exit $f ;;
  *) echo "usage: check_privacy.sh [analytics|discord|network]"; exit 2 ;;
esac
