#!/usr/bin/env python3
"""
Send cards to your Tidbyt or Tronbyt.

  python run.py pi --preview       save the card as preview/pi.webp, no Tidbyt needed
  python run.py pi                 add it to the display's rotation
  python run.py pi --now           put it on the screen straight away
  python run.py all --every 15     send every card, again every 15 minutes, until you press Ctrl+C
"""
import argparse
import importlib
import os
import sys
import time

CARDS = "iss spacex quakes daylight pi prime binary epoch countries crewtemp irishword wilde".split()


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("card", nargs="+", choices=CARDS + ["all"], metavar="card", help="all, or any of: " + ", ".join(CARDS))
    p.add_argument("--preview", action="store_true", help="save a picture file instead of sending")
    p.add_argument("--now", action="store_true", help="show it on the screen straight away")
    p.add_argument("--every", type=int, metavar="MINUTES", help="keep going, this often")
    a = p.parse_args()
    if a.every is not None and a.every < 1:
        p.error("--every needs at least 1 minute")
    from lib import tidbyt
    tidbyt.NOW = a.now
    while True:
        failed = 0
        for name in CARDS if "all" in a.card else a.card:
            if a.preview:
                os.makedirs("preview", exist_ok=True)
                tidbyt.PREVIEW = os.path.join("preview", name + ".webp")
            try:
                failed += bool(importlib.import_module("cards." + name).run_once())
            except Exception as e:                    # one card failing should not stop the rest
                failed += 1
                print(f"{name}: {type(e).__name__}: {e}")
        if not a.every:
            return 1 if failed else 0
        time.sleep(a.every * 60)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        pass
