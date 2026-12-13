#!/bin/sh
# Start every container that Docker failed to start, such as one whose NFS volume could not
# be mounted while TrueNAS was down (agents/plans/home-overhaul.md, "Start-up waits for the
# NAS"). Docker does not retry those itself. Only containers with a restart policy and a
# start error are touched: one stopped by hand has no error and stays stopped.
# Installed by ansible/docker.yml; run by docker-reconcile.timer and nas-wait.service.
set -u
docker ps -aq --filter status=created --filter status=exited | while read -r id; do
  state=$(docker inspect -f '{{.HostConfig.RestartPolicy.Name}}|{{.State.Error}}|{{.Name}}' "$id")
  policy=${state%%|*}; rest=${state#*|}; err=${rest%|*}; name=${rest##*|}
  [ "$policy" = no ] || [ -z "$policy" ] && continue
  [ -z "$err" ] && continue
  echo "starting $name (last error: $err)"
  docker start "$id" >/dev/null || echo "still failing: $name"
done
