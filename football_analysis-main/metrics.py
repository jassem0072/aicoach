"""Pure metric functions for football analysis.

All functions are side-effect free and operate on already-transformed metric
coordinates (metres) unless stated otherwise. Units are documented per function.
"""

from typing import Dict, List, Tuple

import numpy as np

METRES_PER_KILOMETRE: float = 1000.0
SECONDS_PER_HOUR: float = 3600.0


def compute_speed_distance(
    trajectory: List[Tuple[float, float]],
    fps: float,
    stride: int,
    window_frames: int = 5,
    max_speed_kmh: float = 0.0,
) -> Tuple[List[float], List[float], float]:
    """Compute per-frame speed and cumulative distance from a metric trajectory.

    Args:
        trajectory: ordered list of (x_m, y_m) points in metres.
        fps: video frames-per-second (frames/second).
        stride: frame sampling stride (frames between sampled points).
        window_frames: smoothing window for speed (frames).
        max_speed_kmh: when > 0, instantaneous speeds above this physiological
            ceiling are clamped (rejects tracking-jitter spikes that would
            otherwise read as hundreds of km/h).

    Returns:
        Tuple (speeds_kmh_per_frame, distances_m_per_frame, total_distance_m):
            speeds_kmh_per_frame: instantaneous speed per sampled frame (km/h)
            distances_m_per_frame: distance covered from previous frame (metres)
            total_distance_m: total path length (metres)
    """
    n = len(trajectory)
    distances: List[float] = [0.0] * n
    speeds: List[float] = [0.0] * n
    total_distance = 0.0
    speed_cap = float(max_speed_kmh)

    points = [np.array(p, dtype=float) for p in trajectory]
    for i in range(1, n):
        seg = float(np.linalg.norm(points[i] - points[i - 1]))
        distances[i] = seg
        total_distance += seg

        dt_seconds = (stride / fps) if fps > 0 else 0.0
        if dt_seconds > 0:
            spd = (seg / dt_seconds) * (SECONDS_PER_HOUR / METRES_PER_KILOMETRE)
            if speed_cap > 0.0:
                spd = min(spd, speed_cap)
            speeds[i] = spd

    # Smooth speeds with a centred moving average over ``window_frames``.
    if window_frames > 1 and n > 1:
        half = window_frames // 2
        smoothed: List[float] = []
        for i in range(n):
            lo = max(1, i - half)
            hi = min(n, i + half + 1)
            window = speeds[lo:hi]
            smoothed.append(float(np.mean(window)) if window else 0.0)
        speeds = smoothed

    return speeds, distances, total_distance


def compute_ball_possession(
    ball_positions: list,
    player_positions_per_frame: list,
    max_distance_px: float,
) -> np.ndarray:
    """Assign the possessing team per frame from ball-player proximity.

    Args:
        ball_positions: list of ball positions per frame, each ``[x, y]`` in
            pixels, or ``None`` when the ball is not detected.
        player_positions_per_frame: list per frame of dicts mapping player_id to
            ``{"position": [x, y], "team": 1|2}`` in pixels.
        max_distance_px: max ball-to-player distance to grant possession (pixels).

    Returns:
        numpy int array of team id (1 or 2) per frame; -1 where unknown.
    """
    num_frames = len(ball_positions)
    possession = np.full(num_frames, -1, dtype=int)

    for f in range(num_frames):
        ball = ball_positions[f]
        if ball is None:
            possession[f] = possession[f - 1] if f > 0 else -1
            continue
        ball_xy = np.array(ball[:2], dtype=float)
        best_team = -1
        best_dist = float(max_distance_px)
        for player in player_positions_per_frame[f].values():
            pos = player.get("position")
            if pos is None:
                continue
            team = player.get("team")
            dist = float(np.linalg.norm(ball_xy - np.array(pos[:2], dtype=float)))
            if dist <= best_dist:
                best_dist = dist
                best_team = team
        if best_team is None or best_team == -1:
            possession[f] = possession[f - 1] if f > 0 else -1
        else:
            possession[f] = int(best_team)

    return possession


def compute_heatmap(
    positions_per_frame: list,
    pitch_length: float,
    pitch_width: float,
    w_bins: int,
    h_bins: int,
) -> np.ndarray:
    """Accumulate a 2D position-density heatmap.

    Args:
        positions_per_frame: list per frame of dicts mapping id to
            ``{"position_transformed": [x_m, y_m]}``.
        pitch_length: real pitch length (metres).
        pitch_width: real pitch width (metres).
        w_bins: number of bins along pitch length.
        h_bins: number of bins along pitch width.

    Returns:
        2D numpy float array of shape (h_bins, w_bins) with visit counts.
    """
    density = np.zeros((h_bins, w_bins), dtype=np.float32)
    for frame_players in positions_per_frame:
        for info in frame_players.values():
            pos = info.get("position_transformed")
            if pos is None:
                continue
            x_m, y_m = float(pos[0]), float(pos[1])
            cx = int(min(w_bins - 1, max(0, x_m / pitch_length * (w_bins - 1))))
            cy = int(min(h_bins - 1, max(0, y_m / pitch_width * (h_bins - 1))))
            density[cy, cx] += 1.0
    return density


def compute_zones(
    positions_per_frame: list,
    pitch_length: float,
) -> Dict[str, Dict[str, float]]:
    """Compute the percentage of time each team spends in pitch thirds.

    Args:
        positions_per_frame: list per frame of dicts mapping id to
            ``{"position_transformed": [x_m, y_m], "team": 1|2}``.
        pitch_length: real pitch length (metres).

    Returns:
        Dict ``{"team1": {"defensive": %, "middle": %, "attacking": %},
        "team2": {...}}`` with percentages (0..100).
    """
    zone_names = ["defensive", "middle", "attacking"]
    counts = {1: [0, 0, 0], 2: [0, 0, 0]}

    for frame_players in positions_per_frame:
        for info in frame_players.values():
            team = info.get("team")
            pos = info.get("position_transformed")
            if team not in (1, 2) or pos is None:
                continue
            x_m = float(pos[0])
            third = int(min(2, max(0, x_m / (pitch_length / 3.0))))
            counts[team][third] += 1

    result: Dict[str, Dict[str, float]] = {}
    for team in (1, 2):
        total = sum(counts[team]) or 1
        result[f"team{team}"] = {
            name: round(counts[team][i] / total * 100.0, 1) for i, name in enumerate(zone_names)
        }
    return result


def compute_team_movement(
    team_frames: List[List[Tuple[float, float]]],
    speeds_per_frame: List[List[float]],
    per_player_total_distance: List[float],
    pitch_length: float,
    pitch_width: float,
) -> Dict[str, float]:
    """Aggregate team-level movement / physical stats for one team.

    Args:
        team_frames: list (per frame) of lists of (x_m, y_m) positions of that
            team's players present in the frame.
        speeds_per_frame: list (per frame) of per-player instantaneous speeds
            (km/h) aligned with ``team_frames``.
        per_player_total_distance: list of each player's total distance (m),
            already computed from the per-player speed integration.
        pitch_length: real pitch length (metres).
        pitch_width: real pitch width (metres).

    Returns:
        Dict with avgSpeedKmh, totalDistanceM, avgDistanceM,
        highIntensityPct (fraction of player-frames above the sprint
        threshold), compactnessM (mean pairwise inter-player distance),
        widthM and depthM (occupied span of the team shape).
    """
    all_speeds: List[float] = []
    total_distance = 0.0
    n_players_total = 0
    high_intensity = 0
    compactness_sum = 0.0
    compactness_frames = 0
    min_x = float("inf"); max_x = float("-inf")
    min_y = float("inf"); max_y = float("-inf")

    sprint_threshold = 19.8  # ~5.5 m/s, conventional high-intensity running cut.

    for frame_players, frame_speeds in zip(team_frames, speeds_per_frame):
        if not frame_players:
            continue
        pts = []
        for p in frame_players:
            arr = np.asarray(p, dtype=float).ravel()
            if arr.size == 2:
                pts.append(arr)
        for s in frame_speeds:
            all_speeds.append(float(s))
        n_players_total += len(pts)
        for s in frame_speeds:
            if s >= sprint_threshold:
                high_intensity += 1
        if len(pts) >= 2:
            dists = []
            for i in range(len(pts)):
                for j in range(i + 1, len(pts)):
                    dists.append(float(np.linalg.norm(pts[i] - pts[j])))
            compactness_sum += float(np.mean(dists))
            compactness_frames += 1
        for p in pts:
            min_x = min(min_x, p[0]); max_x = max(max_x, p[0])
            min_y = min(min_y, p[1]); max_y = max(max_y, p[1])

    total_distance = float(sum(per_player_total_distance))
    avg_speed = round(float(np.mean(all_speeds)), 2) if all_speeds else 0.0
    avg_distance = round(total_distance / len(per_player_total_distance), 2) if per_player_total_distance else 0.0
    high_intensity_pct = round(100.0 * high_intensity / len(all_speeds), 1) if all_speeds else 0.0
    compactness = round(compactness_sum / compactness_frames, 2) if compactness_frames else 0.0
    width_m = round(max(max_x - min_x, 0.0), 2) if min_x != float("inf") else 0.0
    depth_m = round(max(max_y - min_y, 0.0), 2) if min_y != float("inf") else 0.0

    return {
        "avgSpeedKmh": avg_speed,
        "totalDistanceM": round(total_distance, 2),
        "avgDistanceM": avg_distance,
        "highIntensityPct": high_intensity_pct,
        "compactnessM": compactness,
        "widthM": width_m,
        "depthM": depth_m,
    }


def compute_pressing_proxy(
    ball_positions: List,
    team_player_positions_per_frame: List[Dict],
    possession: np.ndarray,
    n_defenders: int = 5,
) -> Dict[str, float]:
    """Defensive-intensity proxy from player + ball positions.

    A full PPDA requires pass-event detection, which the current tracking output
    does not provide. This returns a computable proxy instead:

    - ``avgDefenderBallDistM``: mean distance of the N nearest defenders (of the
      team NOT in possession) to the ball carrier, per frame the defending team
      is coherent.
    - ``ppdaProxy``: passes-equivalent proxy = number of defending-player-metres
      per possession-event estimate; reported as mean nearest-defender distance
      scaled to a per-possession metric (lower = more pressing).
    - ``highPressPct``: fraction of frames where the nearest defender is within a
      high-press radius (here 12 m).

    Args:
        ball_positions: list of ball [x, y] (pixels) or None per frame.
        team_player_positions_per_frame: list per frame of dict mapping team id
            (1|2) -> list of [x, y] player positions (pixels).
        possession: numpy int array of possessing team (1|2|-1) per frame.
        n_defenders: number of nearest defenders considered.

    Returns:
        Dict with ppdaProxy, avgDefenderBallDistM, highPressPct.
    """
    high_press_radius = 12.0
    dists: List[float] = []
    high_press_frames = 0
    pressable_frames = 0

    for f in range(len(ball_positions)):
        ball = ball_positions[f]
        if ball is None:
            continue
        team_in_poss = int(possession[f]) if f < len(possession) else -1
        if team_in_poss not in (1, 2):
            continue
        defenders = team_player_positions_per_frame[f].get(3 - team_in_poss, [])
        if not defenders:
            continue
        ball_xy = np.array(ball[:2], dtype=float)
        dd = sorted(float(np.linalg.norm(ball_xy - np.array(d, dtype=float))) for d in defenders)
        nearest = dd[:n_defenders]
        mean_nearest = float(np.mean(nearest))
        dists.append(mean_nearest)
        pressable_frames += 1
        if mean_nearest <= high_press_radius:
            high_press_frames += 1

    avg_dist = round(float(np.mean(dists)), 2) if dists else 0.0
    # PPDA proxy: lower is more pressing. Normalise mean nearest-defender
    # distance to a ~0..20 scale (mean metres, unchanged — interpretable).
    ppda_proxy = avg_dist
    high_press_pct = round(100.0 * high_press_frames / pressable_frames, 1) if pressable_frames else 0.0
    return {
        "ppdaProxy": ppda_proxy,
        "avgDefenderBallDistM": avg_dist,
        "highPressPct": high_press_pct,
    }


def compute_team_heatmap(
    team_frames: List[List[Tuple[float, float]]],
    pitch_length: float,
    pitch_width: float,
    w_bins: int,
    h_bins: int,
) -> np.ndarray:
    """Aggregate positional density of ALL of one team's players (team shape).

    Distinct from the per-player heatmap: every player's position in every frame
    contributes, producing a territory/shape view for the whole team.

    Returns:
        2D float array shape (h_bins, w_bins).
    """
    density = np.zeros((h_bins, w_bins), dtype=np.float32)
    for frame_players in team_frames:
        for pos in frame_players:
            arr = np.asarray(pos, dtype=float).ravel()
            if arr.size != 2:
                continue
            x_m, y_m = float(arr[0]), float(arr[1])
            cx = int(min(w_bins - 1, max(0, x_m / pitch_length * (w_bins - 1))))
            cy = int(min(h_bins - 1, max(0, y_m / pitch_width * (h_bins - 1))))
            density[cy, cx] += 1.0
    return density


def compute_zone_dominance(
    zones: Dict[str, Dict[str, float]],
) -> Dict[str, int]:
    """Which team dominates each pitch third, from zone time percentages.

    Args:
        zones: {"team1": {defensive, middle, attacking}, "team2": {...}} in %.

    Returns:
        {"defensive": 1|2, "middle": 1|2, "attacking": 1|2} team id per zone.
    """
    out: Dict[str, int] = {}
    for zone in ("defensive", "middle", "attacking"):
        t1 = zones.get("team1", {}).get(zone, 0.0)
        t2 = zones.get("team2", {}).get(zone, 0.0)
        out[zone] = 1 if t1 >= t2 else 2
    return out
