#!/bin/sh
# Create Artifact Keeper's pull-through (remote) repositories, cap each one, and
# keep one idle rule per idle-days value assigned to the remotes that use it.
# Safe to run again: an existing repository is left as it is and only its cap is
# set again; each rule is created once and then updated in place, and an idle
# rule no remote uses any more is deleted. The repository settings live here, so a rebuilt cache-1 gets them
# back from the repo instead of a backup (agents/decisions/backup-tiers.md, rebuildable
# state).
#
# Usage: ./cache-remotes.sh [base URL]     default http://10.22.33.137
# Reads remotes.txt in this folder.
# Needs: bao (logged in), curl, jq.
#
# The repositories and their caps are in remotes.txt next to this script. Each
# cap evicts the least recently used entries of its own repository. The caps may
# add up to more than the disk: the instance-wide ceiling (STORAGE_QUOTA_BYTES in
# compose.yaml) is the hard limit, and at it the cache serves without storing.
# The idle rules delete entries not fetched for each remote's idle days (the
# fourth column), so the cache drains even when no repository reaches its cap.
set -eu
cd "$(dirname "$0")"

base=${1:-http://10.22.33.137}
GB=1000000000
POLICY=cache-idle   # each rule is named cache-idle-<days>d
remotes=$(grep -vE '^\s*(#|$)' remotes.txt)

ceiling=$(sed -n 's/^ *STORAGE_QUOTA_BYTES: *"\{0,1\}\([0-9]*\)"\{0,1\}.*/\1/p' compose.yaml)
[ -n "$ceiling" ] || { echo "no STORAGE_QUOTA_BYTES in compose.yaml" >&2; exit 1; }
over=$(echo "$remotes" | awk -v c="$ceiling" -v g="$GB" '$3 * g > c { print $1 }')
[ -z "$over" ] || { echo "caps over the $((ceiling / GB)) GB ceiling: $over" >&2; exit 1; }
bad=$(echo "$remotes" | awk '$4 !~ /^[1-9][0-9]*$/ { print $1 }')
[ -z "$bad" ] || { echo "idle days missing or not a whole number: $bad" >&2; exit 1; }

password=$(bao kv get -mount=kv -field=admin_password homelab/artifact-keeper)
token=$(jq -nc --arg p "$password" '{username: "admin", password: $p}' |
  curl -sf -H 'Content-Type: application/json' --data @- "$base/api/v1/auth/login" |
  jq -r .access_token)
[ -n "$token" ] && [ "$token" != null ] || { echo "login failed" >&2; exit 1; }

# api METHOD PATH [curl args]: prints the HTTP status; on a failure also the
# body, and returns 1 so the script stops.
api() {
  method=$1 path=$2
  shift 2
  out=$(curl -s -w '\n%{http_code}' -X "$method" -H "Authorization: Bearer $token" \
    -H 'Content-Type: application/json' "$@" "$base/api/v1/$path")
  code=$(printf '%s\n' "$out" | tail -n 1)
  case $code in
    2*) echo "$code" ;;
    *) echo "$code $(printf '%s\n' "$out" | sed '$d')" >&2; return 1 ;;
  esac
}

echo "$remotes" | while read -r key format cap _idle url; do
  [ -n "$key" ] || continue
  code=$(curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $token" \
    "$base/api/v1/repositories/$key")
  if [ "$code" = 404 ]; then
    body=$(jq -nc --arg k "$key" --arg f "$format" --arg u "$url" \
      '{key: $k, name: $k, format: $f, repo_type: "remote", visibility: "public", upstream_url: $u}')
    r=$(api POST repositories -d "$body")
    echo "$key: created ($r)"
  else
    echo "$key: exists ($code)"
  fi
  r=$(api PUT "repositories/$key/proxy-cache-cap" -d "{\"cap_bytes\": $((cap * GB))}")
  echo "$key: cap $cap GB ($r)"
done

# The idle rules: one no_downloads_days policy per idle-days value in
# remotes.txt, assigned to the remotes with that value. A rule goes by when an
# entry was last served, not when it was cached. A global (applies_to_all)
# policy would not reach a remote's cache, so each is assigned explicitly. They
# run every 6 hours (the backend's default cadence).
policies=$(curl -sf -H "Authorization: Bearer $token" "$base/api/v1/admin/lifecycle")
for days in $(echo "$remotes" | awk '{ print $4 }' | sort -un); do
  name="$POLICY-${days}d"
  ids=$(echo "$remotes" | awk -v d="$days" '$4 == d { print $1 }' | while read -r key; do
    curl -sf -H "Authorization: Bearer $token" "$base/api/v1/repositories/$key" | jq -r .id
  done | jq -Rsc 'split("\n") | map(select(length > 0))')
  rule=$(jq -nc --arg n "$name" --argjson d "$days" --argjson ids "$ids" \
    '{name: $n, policy_type: "no_downloads_days", config: {days: $d}, repository_ids: $ids,
      description: "Cache entries not fetched for this many days (cache-remotes.sh)", enabled: true}')
  policy=$(echo "$policies" | jq -r --arg n "$name" '.[] | select(.name == $n) | .id')
  if [ -z "$policy" ]; then
    r=$(api POST admin/lifecycle -d "$rule")
    echo "$name: created, $days days on $(echo "$ids" | jq length) repositories ($r)"
  else
    r=$(api PATCH "admin/lifecycle/$policy" -d "$(echo "$rule" | jq -c 'del(.policy_type)')")
    echo "$name: updated, $days days on $(echo "$ids" | jq length) repositories ($r)"
  fi
done

# Delete idle rules no value in remotes.txt asks for any more, including the
# single 30-day cache-idle rule this script made before 2026-12-01. Only after
# the new rules exist, so the cache is never left without one.
wanted=$(echo "$remotes" | awk -v p="$POLICY" '{ print p "-" $4 "d" }' | sort -u | jq -Rsc 'split("\n") | map(select(length > 0))')
echo "$policies" | jq -r --arg p "$POLICY" --argjson w "$wanted" \
  '.[] | select((.name == $p or (.name | startswith($p + "-"))) and (.name | IN($w[]) | not)) | "\(.id) \(.name)"' |
while read -r id name; do
  r=$(api DELETE "admin/lifecycle/$id")
  echo "$name: deleted, no remote uses it ($r)"
done
