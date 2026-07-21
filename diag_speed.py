"""Diagnostic: run pipeline on real video (frame-capped) and dump per-player
speed/distance diagnostics to find why speed/distance are 0.

Run inside the analysis container:
  docker exec -i aicoach-analysis python /app/diag_speed.py
"""
import json
import os
import sys
from pathlib import Path

BASE = Path("/app")
sys.path.insert(0, str(BASE))

os.environ.setdefault("ANALYSIS_PITCH_FILTER", "1")

from config import AnalysisConfig
from pipeline import AnalysisPipeline

VIDEO = str(BASE / "input_videos" / "real_madrid_psg_20min.mp4")

# Frame cap to keep it fast but still have motion. iter_frames ignores the
# MAX_FRAMES env, so cap the generator directly.
CAP = 400  # ~ up to 400 sampled frames
def capped(it, n):
    for i, (idx, f) in enumerate(it):
        if i >= n:
            return
        yield idx, f
FRAME_CAP = lambda path: capped(iter_frames(path, cfg), CAP)

cfg = AnalysisConfig(model_path="yolov8x.pt")
pipe = AnalysisPipeline(cfg)

# Monkeypatch pipeline.run is hard; instead replicate the relevant slice directly.
from calibration import PitchCalibrator
from metrics import compute_speed_distance
from tracker import Tracker
from detector import Detector
from video_reader import get_video_metadata, iter_frames
from config import AnalysisConfig as C
import numpy as np

meta = get_video_metadata(VIDEO, cfg)
print("META:", {k: (round(v, 2) if isinstance(v, float) else v) for k, v in meta.items()})

stride = meta["stride"]
total_frames = meta["total_frames"]
fps = meta["fps"]

# Detect
det = Detector(cfg)
detections = det.predict((f for _, f in FRAME_CAP(VIDEO)),
                         progress_callback=lambda b, t: print("  detect batch", b))

# Track
tr = Tracker(cfg)
tracks = tr.track((f for _, f in FRAME_CAP(VIDEO)), detections, read_from_stub=False)
tr.add_positions(tracks)

# Calibrate (with auto-detection; try a few early frames for a valid quad)
cal = PitchCalibrator(meta["width"], meta["height"], cfg)
for k in range(0, 10):
    ff = next(iter_frames(VIDEO, cfg))[1]
    cal = PitchCalibrator(meta["width"], meta["height"], cfg, first_frame=ff)
    if cal.used_autocalib:
        break
print("used_autocalib:", cal.used_autocalib, "src_quad:", None if cal.src_quad is None else cal.src_quad.tolist())
cal.add_transformed_positions(tracks)

# Inspect raw sample before distance
sample_pid = None
for f, fr in enumerate(tracks["players"]):
    if fr:
        sample_pid = next(iter(fr))
        break

print("\n=== RAW SAMPLE (first player with a track) ===")
if sample_pid is not None and tracks["players"][0]:
    info = tracks["players"][0][sample_pid]
    print("pid", sample_pid, "position(px):", info.get("position"),
          "position_transformed(m):", info.get("position_transformed"))

# Show transformed trajectory length for a few players
counts = {}
for f, fr in enumerate(tracks["players"]):
    for pid, info in fr.items():
        pt = info.get("position_transformed")
        counts.setdefault(pid, []).append(pt)

print("\n=== PER-PLAYER transformed trajectory sample ===")
n_shown = 0
for pid, pts in list(counts.items())[:5]:
    valid = [p for p in pts if p is not None]
    print(f"pid {pid}: n_frames={len(pts)} valid_transformed={len(valid)} "
          f"first3={valid[:3]}")

# Replicate aggregator speed/distance for all players
meta_dict = {
    "total_frames": total_frames,
    "analyzed_frames": (total_frames + stride - 1) // stride,
    "fps": fps,
    "duration_s": total_frames / fps if fps > 0 else 0,
    "sample_stride": stride,
}

speed_stats = {}
for f, fr in enumerate(tracks["players"]):
    for pid, info in fr.items():
        pid = int(pid)
        pt = info.get("position_transformed")
        rec = speed_stats.get(pid)
        if rec is None:
            rec = {"traj": [], "team": info.get("team", 0)}
            speed_stats[pid] = rec
        if pt is not None:
            rec["traj"].append((float(pt[0]), float(pt[1])))

print("\n=== PER-PLAYER speed/distance (as aggregator computes) ===")
rows = []
for pid, rec in speed_stats.items():
    speeds, dists, total = compute_speed_distance(rec["traj"], fps, stride, cfg.speed_window_frames, cfg.max_speed_kmh)
    avg = round(float(np.mean(speeds)), 2) if speeds else 0.0
    mx = round(float(np.max(speeds)), 2) if speeds else 0.0
    rows.append((pid, len(rec["traj"]), avg, mx, round(total, 2)))
rows.sort(key=lambda r: -r[4])
print(f"{'pid':>5} {'frames':>7} {'avg_kmh':>9} {'max_kmh':>9} {'dist_m':>9}")
for r in rows[:15]:
    print(f"{r[0]:>5} {r[1]:>7} {r[2]:>9} {r[3]:>9} {r[4]:>9}")
print("TOTAL players:", len(rows))

# Sanity: how many transformed pts are inside pitch bounds [0,23.32]x[0,68]?
inside = 0
outside = 0
for pts in counts.values():
    for p in pts:
        if p is None:
            continue
        if 0 <= p[0] <= meta.get("width", 1) * 0 + 23.32 + 1 and 0 <= p[1] <= 68 + 1:
            inside += 1
        else:
            outside += 1
print(f"\ntransformed pts inside pitch bounds: {inside}, outside: {outside}")

# Save a JSON summary
out = {
    "meta": meta_dict,
    "players": [
        {"id": r[0], "frames": r[1], "speed_avg_kmh": r[2],
         "speed_max_kmh": r[3], "distance_m": r[4]}
        for r in rows
    ],
}
Path("/app/diag_speed_out.json").write_text(json.dumps(out, indent=2))
print("\nWrote /app/diag_speed_out.json")
