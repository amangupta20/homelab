#!/bin/bash
# Called by smartd (-M exec) on the XCP-ng host. Installed by ansible/xcp-ng-host/deploy.sh as
# /usr/local/sbin/smartd-alert; its settings are in /etc/smartmontools/smartd-alert.env (root only).
#
# Every alert goes to ntfy. Critical ones also go by email, but only the first time for each
# problem (SMARTD_PREVCNT=0), so a disk that keeps failing does not fill the inbox; its repeats
# reach ntfy only. Variables are smartd's (man smartd.conf, "-M exec").
set -u
. /etc/smartmontools/smartd-alert.env

type=${SMARTD_FAILTYPE:-unknown}
device=${SMARTD_DEVICEINFO:-${SMARTD_DEVICE:-unknown device}}
message=${SMARTD_MESSAGE:-no message}
host=$(hostname)

case $type in
  Health|FailedHealthCheck|FailedReadSmartData|FailedOpenDevice|Usage|SelfTest|CurrentPendingSector|OfflineUncorrectableSector|EmailTest)
    critical=1 priority=5 ;;
  *)
    critical=0 priority=3 ;;
esac

title="SMART $type on $host"
body="$device
$message

${SMARTD_FULLMESSAGE:-}"

# Secrets travel in curl's config on stdin, never on the command line.
printf 'header = "Authorization: Bearer %s"\n' "$NTFY_TOKEN" | curl -fsS --max-time 30 -K - \
  -H "Title: $title" -H "Priority: $priority" -H "Tags: floppy_disk" \
  --data-binary "$body" "$NTFY_URL/$NTFY_TOPIC" >/dev/null \
  || logger -t smartd-alert "ntfy failed for $type on $device"

if [ "$critical" = 1 ] && [ "${SMARTD_PREVCNT:-0}" = 0 ]; then
  # MAIL_FROM is "Name <address>" (Pigsty's sender); keep the address, use our own name.
  from=${MAIL_FROM##*<}
  from=${from%>}
  mail=$(mktemp)
  trap 'rm -f "$mail"' EXIT
  {
    printf 'From: Disk alerts <%s>\r\nTo: %s\r\nSubject: %s\r\nDate: %s\r\n\r\n' \
      "$from" "$MAIL_TO" "$title" "$(date -R)"
    printf '%s\n' "$body" | sed 's/$/\r/'
  } >"$mail"
  printf 'user = "resend:%s"\n' "$SMTP_PASSWORD" | curl -fsS --max-time 30 -K - \
    --ssl-reqd --url smtp://smtp.resend.com:587 \
    --mail-from "$from" --mail-rcpt "$MAIL_TO" --upload-file "$mail" \
    || logger -t smartd-alert "email failed for $type on $device"
fi
exit 0
