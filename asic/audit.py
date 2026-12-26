"""Reject partial layout runs even when the wrapper returns success."""
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
metrics = json.loads((root / "metrics.json").read_text())
fail = []
for name in ("route__drc_errors", "magic__drc_error__count", "design__lvs_error__count"):
    value = metrics.get(name)
    print(name, value)
    if value != 0:
        fail.append(name)
if metrics.get("klayout__drc_error__count", 0) != 0:
    fail.append("KLayout DRC")
files = [f for f in root.rglob("*.gds") if f.stat().st_size > 0]
print("GDSII files", files)
if not files:
    fail.append("GDSII")
if fail:
    sys.exit("Missing or failed checks: " + ", ".join(fail))
