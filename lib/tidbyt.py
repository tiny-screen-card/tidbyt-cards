"""
Your displays, and sending a finished card to them.

settings.json holds one entry per display (copy settings.example.json to start). It is listed in
.gitignore, so your keys stay on your computer. Without it, cards can still be previewed.

A display with a "server" address is sent its cards by that Tronbyt server. Without one, or with it
left empty, they go through Tidbyt's own service. Both take the same message.
"""
import base64
import json
import math
import os
import urllib.request
from io import BytesIO
from zoneinfo import ZoneInfo

from lib import weatherart, web

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MINE = os.path.join(ROOT, "settings.json")
READY = os.path.exists(MINE)
W, H = 64, 32
CARD_MS = 9400        # every card runs exactly this long
PREVIEW = None        # run.py sets this to a file name: save the card there instead of sending it
NOW = False           # run.py --now: put the card on the screen straight away

with open(MINE if READY else os.path.join(ROOT, "settings.example.json"), encoding="utf-8-sig") as _f:
    DISPLAYS = json.load(_f)["displays"]
TZ = ZoneInfo(DISPLAYS[0]["timezone"])


def display(name):
    return next(d for d in DISPLAYS if d["name"] == name)


def scenery(name):
    return {"mountains": weatherart.mountains, "desert": weatherart.desert}.get(display(name).get("scenery"), weatherart.dublin)


def km_from_home(lat, lon):
    """Distance from the first display."""
    a, b, c, d = map(math.radians, (DISPLAYS[0]["lat"], DISPLAYS[0]["lon"], lat, lon))
    h = math.sin((c - a) / 2) ** 2 + math.cos(a) * math.cos(c) * math.sin((d - b) / 2) ** 2
    return 12742 * math.asin(math.sqrt(h))


def _even(frames, frame_ms):
    """Milliseconds per frame, adding up to CARD_MS so all cards get the same time: a shorter
    card rests on its last frame, a longer one plays slightly faster."""
    ms = list(frame_ms) if isinstance(frame_ms, (list, tuple)) else [frame_ms] * len(frames)
    total = sum(ms)
    if total > CARD_MS:
        ends, at = [], 0
        for m in ms:
            at += m
            ends.append(round(at * CARD_MS / total))
        ms = [e - s for s, e in zip([0] + ends, ends)]
    ms[-1] += CARD_MS - sum(ms)
    return ms


def _encode(frames, frame_ms):
    """A list of 1+ frames -> base64 WebP (still if one frame, animated if more)."""
    buf = BytesIO()
    if len(frames) == 1:
        frames[0].save(buf, format="WebP", lossless=True)
    else:
        frames[0].save(buf, format="WebP", save_all=True, append_images=frames[1:],
                       duration=_even(frames, frame_ms), loop=0, lossless=True)
    return base64.b64encode(buf.getvalue()).decode()


def server(d):
    """Where this display's cards are sent."""
    s = (d.get("server") or "").strip().rstrip("/") or "https://api.tidbyt.com"
    return s if "://" in s else "http://" + s


def _send(d, image, installation_id):
    body = json.dumps({"image": image, "installationID": installation_id, "background": not NOW}).encode()
    req = urllib.request.Request(f"{server(d)}/v0/devices/{d['device_id']}/push", data=body, method="POST",
                                 headers={"Authorization": f"Bearer {d['api_key']}", "Content-Type": "application/json"})
    with web.urlopen(req, timeout=15) as r:
        return r.status


def push_each(build, installation_id, *, frame_ms=50, log=print):
    """Build a card for each display with build(name, lat, lon) and send it there. 0 = all went well."""
    if PREVIEW:
        d = DISPLAYS[0]
        frames = build(d["name"], d["lat"], d["lon"])
        big = [f.resize((512, 256), 0) for f in frames]
        big[0].save(PREVIEW, save_all=True, append_images=big[1:], duration=_even(frames, frame_ms), loop=0, lossless=True)
        log(f"  saved {PREVIEW}")
        return 0
    if not READY:
        log("  No settings.json yet: copy settings.example.json, fill it in, and try again. Or add --preview.")
        return 1
    failed = 0
    for d in DISPLAYS:
        try:
            log(f"  {d['name']} -> HTTP {_send(d, _encode(build(d['name'], d['lat'], d['lon']), frame_ms), installation_id)}")
        except Exception as e:
            failed += 1
            log(f"  {d['name']} -> ERROR: {e}")
    return 1 if failed else 0


def show(frames, installation_id, *, frame_ms=50, log=print):
    """Send the same card to every display."""
    return push_each(lambda *_: frames, installation_id, frame_ms=frame_ms, log=log)
