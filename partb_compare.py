"""Compare the 3 Part B runs: per-player variance of speed/distance."""
import json
from pathlib import Path

runs = {}
for rid in ("run0", "run1", "run2"):
    p = Path(f"/app/partb_{rid}.json")
    runs[rid] = json.loads(p.read_text())

# Index players by id across runs.
all_ids = set()
for rid in runs:
    all_ids.update(p["id"] for p in runs[rid]["players"])
all_ids = sorted(all_ids)

metrics = ["speed_avg_kmh", "speed_max_kmh", "distance_m"]
rows = []
for pid in all_ids:
    vals = {m: [] for m in metrics}
    present = 0
    for rid in runs:
        rec = next((p for p in runs[rid]["players"] if p["id"] == pid), None)
        if rec is None:
            continue
        present += 1
        for m in metrics:
            vals[m].append(rec[m])
    if present < 2:
        continue
    row = {"id": pid, "present": present}
    for m in metrics:
        v = vals[m]
        row[f"{m}_min"] = min(v)
        row[f"{m}_max"] = max(v)
        row[f"{m}_mean"] = sum(v) / len(v)
        if row[f"{m}_mean"] != 0:
            row[f"{m}_spread%"] = (max(v) - min(v)) / abs(row[f"{m}_mean"]) * 100
        else:
            row[f"{m}_spread%"] = 0.0
    rows.append(row)

print(f"Players present in >=2 runs: {len(rows)}")
print(f"{'pid':>5} {'met':>6} {'min':>8} {'max':>8} {'mean':>8} {'spread%':>9}")
for row in rows:
    for m in metrics:
        print(f"{row['id']:>5} {m[:6]:>6} {row[m+'_min']:>8.2f} {row[m+'_max']:>8.2f} {row[m+'_mean']:>8.2f} {row[m+'_spread%']:>8.2f}%")

# Aggregate spread stats.
import statistics
for m in metrics:
    spreads = [r[m + "_spread%"] for r in rows]
    print(f"\n{m}: median spread% = {statistics.median(spreads):.2f}, max spread% = {max(spreads):.2f}, mean spread% = {statistics.mean(spreads):.2f}")

# Count players with spread > 5% (the "coin flip" threshold we want to eliminate)
for m in metrics:
    big = [r for r in rows if r[m + "_spread%"] > 5.0]
    print(f"{m}: {len(big)}/{len(rows)} players with >5% run-to-run spread")
