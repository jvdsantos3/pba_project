"""Sanity check of data/i18n/pt_BR.json: every entry keeps the same placeholders as its English key
(%s, %d, %.1f, %%, {PLAYER}, {RIVAL}) and no entry is empty or identical to its key."""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
d = json.load(open(os.path.join(ROOT, "data", "i18n", "pt_BR.json"), encoding="utf-8"))
bad = []
PH = re.compile(r"%[sd]|%\.\d+f|%%|\{PLAYER\}|\{RIVAL\}")
n = 0
for k, v in d.items():
    if k.startswith("_"):
        continue
    n += 1
    if not v.strip():
        bad.append(("empty", k))
    elif sorted(PH.findall(k)) != sorted(PH.findall(v)):
        bad.append(("placeholders", k, v))
    elif k == v:
        bad.append(("same as key", k))
if bad:
    print("BAD", len(bad))
    for b in bad:
        print("  ", b)
    sys.exit(1)
print(f"OK {n} entries, placeholders match")
