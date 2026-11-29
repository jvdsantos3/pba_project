#!/usr/bin/env bash
# RECON-05: reapply the privacy lockdown of _mods/patch (docs/mods.md section 2) onto the recovered scripts.
# Analytics, Discord and online features go offline; only the Cable Club trade keeps its connection.
# Idempotent: edited lines carry the marker PBA_PRIVACY. Edits no files beyond the ones listed here.
source "$(dirname "$0")/checks/env.sh"
cd "$PROJECT_DIR" || exit 1
# guard FILE 'func prefix' 'stmt1' ['stmt2'...]: insert statements before the first body line of the function
guard() {
  local file="$1" sig="$2"; shift 2
  perl -e '
    my ($file, $sig, @stmts) = @ARGV;
    open my $fh, "<:raw", $file or die "$file: $!"; my @l = <$fh>; close $fh;
    return_if_done: { for (@l) { exit 0 if index($_, "PBA_PRIVACY") >= 0 && index($_, "PBA_PRIVACY:$sig") >= 0 } }
    my $done = 0;
    for my $i (0..$#l) {
      next unless index($l[$i], $sig) == 0;
      my $j = $i + 1; $j++ while $j <= $#l && $l[$j] =~ /^\s*$/;
      my ($ind) = $l[$j] =~ /^(\t*)/;
      my @ins = map { "$ind$_ # PBA_PRIVACY:$sig\n" } @stmts;
      splice @l, $j, 0, @ins; $done = 1; last;
    }
    die "signature not found in $file: $sig\n" unless $done;
    open my $w, ">:raw", $file or die; print $w @l; close $w;
  ' "$file" "$sig" "$@" || exit 1
}
subst() { # subst FILE 'perl-regex-from' 'to'
  perl -0pi -e "s{$2}{$3}g" "$1"
}
printf '{}\n' > data/analytics.json
for f in scripts/analytics.gd scripts/ui/options_screen.gd scripts/challenges/battle_tower.gd; do
  subst "$f" 'OS\.has_feature\("no_analytics"\)' 'true'
done
subst scripts/analytics.gd 'https://api-eu\.mixpanel\.com' ''
guard addons/duckpanel/duckpanel.gd 'func init(' 'return'
guard addons/duckpanel/duckpanel.gd 'func _send_one(' 'return'
guard scripts/challenges/battle_tower.gd 'func request(' 'return {}'
guard scripts/challenges/daily_tower.gd 'func _net(' 'return {}'
guard scripts/challenges/daily_upload.gd 'func submit(' 'return {}'
guard scripts/challenges/daily_upload.gd 'func _process(' 'return'
guard scripts/challenges/daily_upload.gd 'func _send(' 'return {}'
guard scripts/discord_presence.gd 'func _ready(' 'set_process(false)' 'return'
guard scripts/gift/gift_server.gd 'static func _post(' 'return {"ok": false, "error": "offline"}'
guard scripts/league/league_net.gd 'static func request(' 'return {"_status": 0}'
guard scripts/net/net.gd 'func host(' 'if kind_ != TRADE_ONLY_KIND:' $'\tclosed.emit.call_deferred("http")' $'\treturn'
guard scripts/net/net.gd 'func join(' 'if kind_ != TRADE_ONLY_KIND:' $'\tclosed.emit.call_deferred("http")' $'\treturn'
grep -q 'TRADE_ONLY_KIND: =' scripts/net/net.gd || subst scripts/net/net.gd '(const HTTP_TIMEOUT: = 10\.0\n)' '$1const TRADE_ONLY_KIND: = "trade"\n'
subst scripts/ui/cable_club/cable_club_panel.gd '("id": "battle", "label": "BATTLE", "disabled": )Game\.party\.size\(\) < 2' '$1true'
echo "privacy: applied"
