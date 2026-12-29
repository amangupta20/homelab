#!/usr/bin/env python3
"""Alert when Hindsight's saves (retains) are stuck, not when one fails.

Runs every 10 min from hindsight-watch.timer. Settings: /etc/hindsight-watch.env.
Stuck = something is waiting and nothing has been saved since it was first seen.
  1 h  -> ntfy        6 h -> one reminder        each once per problem
  5+ saves given up for good while saving works -> one quiet ntfy a day at most
A problem ends silently with the next successful save.
"""
import datetime as dt, json, os, sys, tempfile, time, urllib.request

WARN, REMIND, GAVE_UP, DAY = 3600, 6 * 3600, 5, 86400


def ts(s):
    return dt.datetime.fromisoformat(s.replace("Z", "+00:00")).timestamp() if s else 0


def reason(op):
    e = " ".join((op.get("error_message") or "").split())
    i = e.find("Error code:")
    return (e[i:] if i >= 0 else e)[:220] or "no error recorded"


def decide(st, now, ops, api_error=None):
    """Update state `st`; return the alerts due as (key, kind, title, text)."""
    st.setdefault("installed", now)
    ops = ops or []
    waiting = [o for o in ops if o["status"] in ("pending", "processing")]
    last_ok = max([ts(o["completed_at"]) for o in ops if o["status"] == "completed"], default=0)
    failed = [o for o in ops if o["status"] == "failed"]
    since = st.get("since")
    if since and not api_error and (
            last_ok > since or (not waiting and (st.get("api") or not st.get("warned")))):
        since = None
        for k in ("since", "warned", "reminded", "api"):
            st.pop(k, None)
    if not since and (waiting or api_error):
        since = st["since"] = now
        st["api"] = bool(api_error)
    elif since and waiting:
        st["api"] = False
    out = []
    if since:
        age = now - since
        errs = [o for o in waiting + failed if o.get("error_message")]
        why = api_error or (reason(max(errs, key=lambda o: ts(o["updated_at"]))) if errs else "no error recorded")
        n = len(waiting) + sum(ts(o["updated_at"]) > since for o in failed)
        text = f"{n} save{'s' * (n != 1)} stuck, nothing saved for {age / 3600:.0f} h. Last error: {why}"
        if api_error:
            text = f"Hindsight's API has not answered for {age / 3600:.0f} h: {why}"
        if age >= REMIND and not st.get("reminded"):
            out.append(("reminded", "warn", "Hindsight is still not saving", text))
        elif age >= WARN and not st.get("warned") and not st.get("reminded"):
            out.append(("warned", "warn", "Hindsight is not saving", text))
    elif not api_error:
        seen = max(st.get("gave_up_at", 0), st["installed"], now - DAY)
        lost = [o for o in failed if ts(o["updated_at"]) > seen]
        if len(lost) >= GAVE_UP:
            out.append(("gave_up_at", "quiet", "Hindsight gave up on some saves",
                        f"{len(lost)} saves failed for good and need a manual retry. Last error: "
                        + reason(max(lost, key=lambda o: ts(o["updated_at"])))))
    return out


def fetch():
    ops = []
    for status in ("pending", "processing", "completed", "failed"):
        r = urllib.request.Request(
            f"{os.environ['HINDSIGHT_URL']}/operations?type=retain&exclude_parents=true&limit=100&status={status}",
            headers={"Authorization": "Bearer " + os.environ["HINDSIGHT_KEY"]})
        with urllib.request.urlopen(r, timeout=30) as f:
            ops += json.load(f)["operations"]
    return ops


def post(url, token, body):
    r = urllib.request.Request(url, json.dumps(body).encode(), {
        "Authorization": "Bearer " + token, "Content-Type": "application/json", "User-Agent": "hindsight-watch"})
    urllib.request.urlopen(r, timeout=20).read()


def send(kind, title, text):
    e = os.environ
    post(e["NTFY_URL"], e["NTFY_TOKEN"], {"topic": e["NTFY_TOPIC"], "title": title, "message": text,
         "priority": {"quiet": 2, "warn": 3}[kind]})


def main():
    if "--test" in sys.argv:
        send("warn", "Test: Hindsight save alert", "This is only a test. Real alerts look like this and say why saving stopped.")
        return print("test sent")
    path = os.path.join(os.environ.get("STATE_DIRECTORY", "/var/lib/hindsight-watch"), "state.json")
    try:
        with open(path) as f:
            st = json.load(f)
    except FileNotFoundError:
        st = {}
    now, ops, err = time.time(), None, None
    try:
        ops = fetch()
    except Exception as x:
        err = f"{type(x).__name__}: {x}"[:200]
    failed = False
    for key, kind, title, text in decide(st, now, ops, err):
        try:
            send(kind, title, text)
            st[key] = now  # only once delivered, so a failed send is tried again
        except Exception as x:
            failed = True
            print(f"could not send '{title}': {type(x).__name__}", file=sys.stderr)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path))
    with os.fdopen(fd, "w") as f:
        json.dump(st, f)
    os.replace(tmp, path)
    print("api error" if err else f"{sum(o['status'] in ('pending', 'processing') for o in ops)} waiting", {k: v for k, v in st.items() if k != "installed"})
    sys.exit(failed)


if __name__ == "__main__":
    main()
