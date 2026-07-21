import os, sys, json, cv2, numpy as np
sys.path.insert(0, '/app')
from trackers import Tracker

VIDEO = os.getenv("TEST_VIDEO", "/app/uploads/videos/neymar_test.mp4")
MAXFRAMES = int(os.getenv("TEST_MAXFRAMES", "120"))  # small sample to stay under Docker Desktop VM RAM

TARGET_W = int(os.getenv("TEST_WIDTH", "640"))   # downscale to limit RAM
SKIP = int(os.getenv("TEST_SKIP", "900"))          # skip initial frames (seek to middle)

cap = cv2.VideoCapture(VIDEO)
skipped = 0
while skipped < SKIP:
    ret, _ = cap.read()
    if not ret:
        break
    skipped += 1
frames = []
while len(frames) < MAXFRAMES:
    ret, f = cap.read()
    if not ret:
        break
    h, w = f.shape[:2]
    if w > TARGET_W:
        f = cv2.resize(f, (TARGET_W, int(h * TARGET_W / w)))
    frames.append(f)
cap.release()
print("frames loaded:", len(frames), flush=True)

tracker = Tracker('/app/yolov8x.pt')
print("tracking...", flush=True)
tracks = tracker.get_object_tracks(frames, read_from_stub=False, stub_path=None)
players = tracks['players']

all_ids = set()
for fr in players:
    all_ids.update(fr.keys())
print("TOTAL unique player track ids (whole clip):", len(all_ids), flush=True)

counts = [len(fr) for fr in players]
print("MAX simultaneous active player tracks:", max(counts), flush=True)
print("MEAN simultaneous active player tracks:", round(sum(counts)/len(counts), 1), flush=True)

def iou(b1, b2):
    x1 = max(b1[0], b2[0]); y1 = max(b1[1], b2[1])
    x2 = min(b1[2], b2[2]); y2 = min(b1[3], b2[3])
    iw = max(0.0, x2 - x1); ih = max(0.0, y2 - y1)
    inter = iw * ih
    a1 = (b1[2]-b1[0]) * (b1[3]-b1[1]); a2 = (b2[2]-b2[0]) * (b2[3]-b2[1])
    u = a1 + a2 - inter
    return inter / u if u > 0 else 0.0

ids = sorted(all_ids)
id_frames = {i: {} for i in ids}
for fi, fr in enumerate(players):
    for tid, det in fr.items():
        id_frames[tid][fi] = det['bbox']

pairs = []
for a in range(len(ids)):
    for b in range(a+1, len(ids)):
        ia, ib = ids[a], ids[b]
        fa, fb = id_frames[ia], id_frames[ib]
        common = set(fa.keys()) & set(fb.keys())
        if not common:
            continue
        ov = sum(1 for f in common if iou(fa[f], fb[f]) > 0.5)
        if ov >= 3:
            pairs.append((ia, ib, ov, len(common)))

dup_ids = set()
for p in pairs:
    dup_ids.add(p[0]); dup_ids.add(p[1])
print("DUPLICATE track pairs (IoU>0.5 in >=3 shared frames):", len(pairs), flush=True)
print("player ids that are duplicates of another id:", len(dup_ids), flush=True)
print("=> estimated UNIQUE physical players =", len(all_ids) - len(dup_ids), flush=True)
for p in pairs[:50]:
    print("  track", p[0], "== track", p[1], " shared_frames=", p[3], " overlapping=", p[2], flush=True)
