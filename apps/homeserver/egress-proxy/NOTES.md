# Egress proxy — notes

The rest of `README.md`: what it took to make Squid and 9router work together.
The build and its checks are in `agents/journal/2026-12-04-9router-egress-via-home.md`.

## Gotchas (found while building it, 2026-12-04)

- Squid sizes a table by the open-file limit at start; Docker's limit is
  about a billion, so Squid fails to allocate it and exits.
  `max_filedescriptors 4096` in `squid.conf` fixes it.
- The image's binary is `/usr/sbin/squid-gnutls`, not `squid`, and it runs
  Squid as a non-root user. Its pid file sits on a tmpfs writable by anyone:
  on disk, a hard kill leaves it behind and every later start fails with
  "Squid is already running".
- The access log is in `docker exec <container> pebble logs squid`, not
  `docker logs`. A tunnel is logged when it closes, so a kept-alive provider
  connection shows up late; `ss` on `proxy-1` shows the live ones.
- On the 9router side the proxy is set by environment variables in the
  router9 compose (`HTTPS_PROXY` and `NODE_USE_ENV_PROXY=1`), not by 9router's
  own outbound-proxy setting: that one is applied only when a dashboard page
  loads, and never reaches System One calls, which use Node's own `fetch`.
