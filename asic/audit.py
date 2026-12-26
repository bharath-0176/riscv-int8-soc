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

# Never accept a green geometry run as proof of electrical closure.
required = (
    "klayout__drc_error__count", "design__xor_difference__count",
    "antenna__violating__nets", "antenna__violating__pins",
    "route__antenna_violation__count", "design__power_grid_violation__count",
    "design__max_slew_violation__count", "design__max_cap_violation__count",
    "design__max_fanout_violation__count", "timing__setup_vio__count",
    "timing__hold_vio__count",
)
for key in required:
    print(key, metrics.get(key))
    if metrics.get(key) != 0:
        fail.append(key)
for key in required[-5:]:
    corners = {k: v for k, v in metrics.items() if k.startswith(key + "__corner:")}
    if len(corners) != 9 or any(v != 0 for v in corners.values()):
        fail.append(key + " across all nine corners")
if fail:
    sys.exit("Electrical checks incomplete or violated: " + ", ".join(fail))
