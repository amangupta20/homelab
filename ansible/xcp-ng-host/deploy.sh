#!/usr/bin/env bash
# Installs smartd's config and alert script on the XCP-ng host (agents/plans/home-overhaul.md, A6).
# A script, not a playbook: the host's own Python is 3.6, older than ansible-core supports.
# Prints no secret. Needs the homelab VM key in root's authorized_keys on the host, and a token
# that can read kv/general/ntfy and kv/general/pigsty (Resend's SMTP, the alert_* fields).
#
#   ./deploy.sh --check   say which files differ from the host's; changes nothing
#   ./deploy.sh           install them and restart smartd
#   ./deploy.sh --test    smartd sends one test alert through the installed script (ntfy and email)
#
# A reinstall or ISO upgrade of XCP-ng replaces the host's system files: run this again after one.
set -euo pipefail
cd "$(dirname "$0")"
host=root@10.22.33.244
key=~/.ssh/homelab_vm
remote() { ssh -i "$key" -o BatchMode=yes "$host" "$@"; }

conf=/etc/smartmontools/smartd.conf
script=/usr/local/sbin/smartd-alert
envfile=/etc/smartmontools/smartd-alert.env

if [[ "${1:-}" == "--test" ]]; then
  # One device, -M test: smartd runs the exec once at start-up. onecheck exits afterwards.
  remote "set -e; t=\$(mktemp); echo '/dev/sda -H -m root -M exec $script -M test' > \$t
          smartd -q onecheck -c \$t >/dev/null; rm -f \$t; echo 'test alert sent'"
  exit 0
fi

rendered=$(mktemp)
trap 'rm -f "$rendered"' EXIT
chmod 600 "$rendered"
BAO_NTFY=$(bao kv get -mount=kv -format=json general/ntfy) \
BAO_MAIL=$(bao kv get -mount=kv -format=json general/pigsty) \
python3 - "$rendered" <<'PY'
import json, os, shlex, sys
n = json.loads(os.environ["BAO_NTFY"])["data"]["data"]
m = json.loads(os.environ["BAO_MAIL"])["data"]["data"]
values = {
    "NTFY_URL": n["url"].rstrip("/"), "NTFY_TOPIC": n["topic"], "NTFY_TOKEN": n["token"],
    "MAIL_FROM": m["alert_email_from"], "MAIL_TO": m["alert_email_to"],
    "SMTP_PASSWORD": m["alert_smtp_password"],
}
with open(sys.argv[1], "w") as f:
    for k, v in values.items():
        f.write(f"{k}={shlex.quote(v)}\n")
PY

sum() { sha256sum | cut -d' ' -f1; }
theirs=$(remote "for f in $conf $script $envfile; do sha256sum 2>/dev/null < \$f | cut -d' ' -f1 || echo none; done")
ours=$(printf '%s\n' "$(sum <smartd.conf)" "$(sum <smartd-alert.sh)" "$(sum <"$rendered")")

if [[ "${1:-}" == "--check" ]]; then
  paste -d' ' <(printf '%s\n' "$conf" "$script" "$envfile") <(paste -d' ' <(echo "$ours") <(echo "$theirs")) |
    while read -r f a b; do [[ $a == "$b" ]] && echo "same    $f" || echo "differs $f"; done
  exit 0
fi

# The host's own config, kept once beside it before the first install.
remote "grep -q 'homelab repo' $conf || cp -a $conf $conf.before-homelab"
remote "umask 077; cat > $envfile" <"$rendered"
remote "cat > $script && chmod 755 $script" <smartd-alert.sh
remote "cat > $conf.new" <smartd.conf
# Refuse a config smartd cannot parse before it replaces the running one.
remote "smartd -q showtests -c $conf.new >/dev/null && mv $conf.new $conf && systemctl restart smartd && systemctl is-active smartd"
