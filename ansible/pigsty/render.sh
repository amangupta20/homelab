#!/usr/bin/env bash
# Writes ~/pigsty/pigsty.yml on the node from pigsty.yml.template and OpenBao, and
# applies patch-node.sh, for what Pigsty has no setting for.
# Prints no secret. Needs a token that can read kv/general/pigsty and kv/general/ntfy.
# Alertmanager sends every alert to ntfy, and CRIT alerts also by email (Resend's SMTP,
# fields alert_* in kv/general/pigsty).
#
#   ./render.sh --check   compare with what is on the node; changes nothing
#   ./render.sh           write it. Applying it is a separate Pigsty playbook run.
set -euo pipefail
cd "$(dirname "$0")"
node=ubuntu@pigsty-1
key=~/.ssh/pigsty
remote() { ssh -i "$key" -o BatchMode=yes "$node" "$@"; }

rendered=$(mktemp)
trap 'rm -f "$rendered"' EXIT
chmod 600 "$rendered"

TS_IP=$(remote tailscale ip -4) \
BAO_JSON=$(bao kv get -mount=kv -format=json general/pigsty) \
python3 - "$rendered" <<'PY'
import json, os, re, sys
secrets = json.loads(os.environ["BAO_JSON"])["data"]["data"]
values = {k.upper(): str(v) for k, v in secrets.items()}
values["TAILSCALE_IP"] = os.environ["TS_IP"]
values["B2_ENDPOINT_HOST"] = secrets["endpoint_url"].removeprefix("https://")
text = open("pigsty.yml.template").read()
missing = sorted(set(re.findall(r"__([A-Z0-9_]+)__", text)) - set(values))
if missing:
    sys.exit(f"not in kv/general/pigsty: {missing}")
text = text[text.index("all:\n"):]  # the header comment stays in the repo
text = re.sub(r"__([A-Z0-9_]+)__", lambda m: values[m.group(1)], text)
open(sys.argv[1], "w").write(text)
PY

if [[ "${1:-}" == "--check" ]]; then
  ours=$(sha256sum <"$rendered" | cut -d' ' -f1)
  theirs=$(remote 'sha256sum < ~/pigsty/pigsty.yml' | cut -d' ' -f1)
  [[ "$ours" == "$theirs" ]] && echo "pigsty.yml matches" || { echo "pigsty.yml differs"; exit 1; }
  exit 0
fi

remote 'umask 077; cat > ~/pigsty/pigsty.yml' <"$rendered"
remote 'bash -s' <patch-node.sh

# Alertmanager's receiver. Pigsty has no setting for it, only this template.
BAO_NTFY=$(bao kv get -mount=kv -format=json general/ntfy) python3 -c '
import json, os
n = json.loads(os.environ["BAO_NTFY"])["data"]["data"]
print(n["url"].rstrip("/") + "/" + n["topic"] + "?template=alertmanager")
print(n["pigsty_token"])' | remote 'python3 -c "
import os, re, sys
url, token = sys.stdin.read().split()
p = os.path.expanduser(\"~/pigsty/roles/infra/templates/prometheus/alertmanager.yml\")
t = re.sub(r\"    # ntfy begin.*?    # ntfy end\\n\", \"\", open(p).read(), flags=re.S)
block = (\"    # ntfy begin\\n    webhook_configs:\\n      - url: \" + repr(url) + \"\\n        send_resolved: true\\n\"
         \"        http_config:\\n          authorization:\\n            type: Bearer\\n\"
         \"            credentials: \" + repr(token) + \"\\n    # ntfy end\\n\")
k = \"  - name: \" + repr(\"default\") + \"\\n\"
assert t.count(k) == 1
open(p, \"w\").write(t.replace(k, k + block))"'
# A second path, email through Resend's SMTP server, so an alert still has a way out when
# ntfy cannot be reached. Both need DNS on the node, so this is not the check from outside
# (lab/systems/backups.md). Only CRIT alerts are mailed, with no "resolved" mail and at most
# one repeat a day, so the inbox does not fill (owner); ntfy keeps every alert. The route
# mails a CRIT alert and continues to the catch-all, which sends everything to ntfy.
# Values travel as JSON on stdin, never as arguments.
bao kv get -mount=kv -format=json general/pigsty | python3 -c '
import json, sys
d = json.load(sys.stdin)["data"]["data"]
print(json.dumps({k: d[k] for k in ("alert_smtp_password", "alert_email_from", "alert_email_to")}))' \
  | remote 'python3 -c "
import json, os, re, sys
e = json.load(sys.stdin)
p = os.path.expanduser(\"~/pigsty/roles/infra/templates/prometheus/alertmanager.yml\")
t = re.sub(r\"    # email begin.*?    # email end\\n\", \"\", open(p).read(), flags=re.S)
t = re.sub(r\"  # routes begin.*?  # routes end\\n\", \"\", t, flags=re.S)
block = (\"    # email begin\\n  - name: email\\n    email_configs:\\n\"
         \"      - to: \" + json.dumps(e[\"alert_email_to\"]) + \"\\n\"
         \"        from: \" + json.dumps(e[\"alert_email_from\"]) + \"\\n\"
         \"        smarthost: smtp.resend.com:587\\n\"
         \"        auth_username: resend\\n\"
         \"        auth_password: \" + json.dumps(e[\"alert_smtp_password\"]) + \"\\n\"
         \"        require_tls: true\\n\"
         \"        send_resolved: false\\n\"
         \"    # email end\\n\")
routes = (\"  # routes begin\\n  routes:\\n\"
          \"    - receiver: email\\n      matchers: [ severity=\\\"CRIT\\\" ]\\n\"
          \"      repeat_interval: 24h\\n      continue: true\\n\"
          \"    - receiver: default\\n\"
          \"  # routes end\\n\")
k = \"    # ntfy end\\n\"
r = \"  repeat_interval: 4h\\n\"
assert t.count(k) == 1 and t.count(r) == 1
open(p, \"w\").write(t.replace(k, k + block).replace(r, r + routes))"'
echo "pigsty.yml written"
