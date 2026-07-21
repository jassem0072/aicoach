"""Part A + Part B verification harness.

Runs the REAL pipeline on a fixed clip 3 times and writes player-stats JSON per
run so we can (a) confirm speeds/distances are plausible and (b) measure
run-to-run variance.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, "/app")

from config import AnalysisConfig, seed_everything
from pipeline import AnalysisPipeline

CLIP = "/app/input_videos/clip_partb.mp4"
RUN_ID = sys.argv[1] if len(sys.argv) > 1 else "run0"
OUT = Path(f"/app/partb_{RUN_ID}.json")

seed_everything()  # deterministic for this run

cfg = AnalysisConfig(model_path="yolov8x.pt")
pipe = AnalysisPipeline(cfg)
result = pipe.run(CLIP, RUN_ID, progress_callback=lambda s, p, m: print(f"[{RUN_ID}] {s} {p}% {m}"))

players = result.get("players", [])
summary = {
    "run": RUN_ID,
    "n_players": len(players),
    "meta": result.get("meta"),
    "players": [
        {
            "id": p["id"],
            "team": p["team"],
            "speed_avg_kmh": p["speed_avg_kmh"],
            "speed_max_kmh": p["speed_max_kmh"],
            "distance_m": p["distance_m"],
            "framesTracked": next(
                (s.get("framesTracked") for s in result.get("playerStats", []) if s.get("playerId") == p["id"]),
                None,
            ),
        }
        for p in players
    ],
}
OUT.write_text(json.dumps(summary, indent=2))
print(f"[{RUN_ID}] wrote {OUT} with {len(players)} players")
# Also dump a compact table
print(f"{'pid':>5} {'team':>4} {'avg':>7} {'max':>7} {'dist':>8} {'frames':>6}")
for p in sorted(summary["players"], key=lambda x: -x["distance_m"])[:20]:
    print(f"{p['id']:>5} {p['team']:>4} {p['speed_avg_kmh']:>7} {p['speed_max_kmh']:>7} {p['distance_m']:>8} {str(p['framesTracked']):>6}")
