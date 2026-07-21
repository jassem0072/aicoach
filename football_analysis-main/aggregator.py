"""Report builder.

Assembles the final analysis result dict from tracks, metrics and assignment
data. The schema includes the new structured keys plus all legacy keys required
for backward compatibility with the NestJS backend.
"""

from typing import Dict, List

import numpy as np

from config import AnalysisConfig
from metrics import compute_zones
from team_classifier import TeamClassifier


def build_report(
    tracks: dict,
    meta: dict,
    team_assigner: TeamClassifier,
    ball_possession: np.ndarray,
    config: AnalysisConfig,
) -> dict:
    """Build the full analysis result dictionary.

    Args:
        tracks: tracked objects with ``position_transformed`` and ``team`` added.
        meta: dict with keys total_frames, analyzed_frames, fps, duration_s.
        team_assigner: fitted :class:`TeamClassifier` for team colours.
        ball_possession: numpy int array of team id (1|2) per frame.
        config: :class:`AnalysisConfig` supplying pitch dims / heatmap bins.

    Returns:
        Result dict with both new and legacy keys.
    """
    player_stats: List[Dict] = []
    heatmap_acc = {1: np.zeros((config.heatmap_h_bins, config.heatmap_w_bins), dtype=np.float32),
                   2: np.zeros((config.heatmap_h_bins, config.heatmap_w_bins), dtype=np.float32)}

    speed_stats: Dict[int, Dict] = {}
    zone_input = []

    # Per-frame, per-team collections used for team-level stats.
    frame_team_pos_m: Dict[int, List[List[Tuple[float, float]]]] = {1: [], 2: []}
    frame_team_pos_px: Dict[int, List[List[List[float]]]] = {1: [], 2: []}
    pid_frame_list: Dict[int, List[int]] = {}  # pid -> ordered frame indices

    for frame_num, frame_players in enumerate(tracks["players"]):
        frame_positions: Dict = {}
        frame_team_pos_m[1].append([])
        frame_team_pos_m[2].append([])
        frame_team_pos_px[1].append([])
        frame_team_pos_px[2].append([])
        for pid, info in frame_players.items():
            pid = int(pid)
            team = int(info.get("team", 0))
            pos_t = info.get("position_transformed")
            pos = info.get("position")
            rec = speed_stats.get(pid)
            if rec is None:
                rec = {
                    "id": pid,
                    "team": team,
                    "traj": [],
                    "speed_sum": 0.0,
                    "speed_samples": 0,
                    "speed_max": 0.0,
                    "distance": 0.0,
                    "positions": [],
                }
                speed_stats[pid] = rec
            rec["team"] = team
            pid_frame_list.setdefault(pid, []).append(frame_num)
            if pos_t is not None:
                rec["traj"].append((float(pos_t[0]), float(pos_t[1])))
                rec["positions"].append([round(float(pos_t[0]), 2), round(float(pos_t[1]), 2)])
                cx = int(min(config.heatmap_w_bins - 1, max(0, float(pos_t[0]) / config.pitch_length_m * (config.heatmap_w_bins - 1))))
                cy = int(min(config.heatmap_h_bins - 1, max(0, float(pos_t[1]) / config.pitch_width_m * (config.heatmap_h_bins - 1))))
                if team in heatmap_acc:
                    heatmap_acc[team][cy, cx] += 1.0
                if team in frame_team_pos_m:
                    frame_team_pos_m[team][-1].append((float(pos_t[0]), float(pos_t[1])))
                if team in frame_team_pos_px and pos is not None:
                    frame_team_pos_px[team][-1].append([float(pos[0]), float(pos[1])])
            frame_positions[pid] = {"position": pos, "team": team, "position_transformed": pos_t}
        zone_input.append(frame_positions)

    from metrics import compute_speed_distance

    players: List[dict] = []
    player_speed_map: Dict[int, List[float]] = {}
    player_dist_map: Dict[int, float] = {}
    for pid, rec in speed_stats.items():
        speeds, distances, total_distance = compute_speed_distance(
            rec["traj"], meta["fps"], meta["sample_stride"], config.speed_window_frames,
            config.max_speed_kmh,
        )
        player_speed_map[pid] = speeds
        player_dist_map[pid] = total_distance
        avg_speed = round(float(np.mean(speeds)) if speeds else 0.0, 2)
        max_speed = round(float(np.max(speeds)) if speeds else 0.0, 2)
        players.append({
            "id": pid,
            "team": rec["team"],
            "speed_avg_kmh": avg_speed,
            "speed_max_kmh": max_speed,
            "distance_m": round(total_distance, 2),
        })

    # Ball possession percentages.
    team_1_frames = int(np.sum(ball_possession == 1))
    team_2_frames = int(np.sum(ball_possession == 2))
    total_control = team_1_frames + team_2_frames
    team_a_pct = round(team_1_frames / total_control * 100, 2) if total_control > 0 else 0.0
    team_b_pct = round(team_2_frames / total_control * 100, 2) if total_control > 0 else 0.0

    def bgr_to_hex(bgr) -> str:
        b, g, r = int(bgr[0]), int(bgr[1]), int(bgr[2])
        return f"#{r:02x}{g:02x}{b:02x}"

    team_a_color = bgr_to_hex(team_assigner.team_colors.get(1, [255, 255, 255]))
    team_b_color = bgr_to_hex(team_assigner.team_colors.get(2, [0, 0, 0]))

    heatmap_team_a = heatmap_acc[1]
    heatmap_team_b = heatmap_acc[2]

    zones = compute_zones(zone_input, config.pitch_length_m)

    peak_players = max((len(fp) for fp in tracks["players"]), default=0)

    # Compute per-player framesTracked and ballTouches from raw tracks.
    frames_tracked: Dict[int, int] = {}
    ball_touches: Dict[int, int] = {}
    for frame_num, frame_players in enumerate(tracks["players"]):
        for pid, info in frame_players.items():
            pid_i = int(pid)
            frames_tracked[pid_i] = frames_tracked.get(pid_i, 0) + 1
            if info.get("has_ball"):
                ball_touches[pid_i] = ball_touches.get(pid_i, 0) + 1

    # Average pitch position per player for zone + formation data.
    pos_acc: Dict[int, List[float]] = {}
    for frame_players in tracks["players"]:
        for pid, info in frame_players.items():
            pid_i = int(pid)
            pos_t = info.get("position_transformed")
            if pos_t is not None:
                pos_acc.setdefault(pid_i, []).append([float(pos_t[0]), float(pos_t[1])])

    formation_out = {1: [], 2: []}
    for team in (1, 2):
        for p in players:
            if p["team"] != team:
                continue
            pts = pos_acc.get(p["id"], [])
            if pts:
                avg_x = sum(pt[0] for pt in pts) / len(pts)
                avg_y = sum(pt[1] for pt in pts) / len(pts)
                formation_out[team].append({
                    "playerId": p["id"],
                    "x": round(avg_x, 2),
                    "y": round(avg_y, 2),
                })

    # Legacy playerStats rows.
    legacy_player_stats = []
    for p in players:
        legacy_player_stats.append({
            "playerId": p["id"],
            "team": p["team"],
            "speedAvg": p["speed_avg_kmh"],
            "speedMax": p["speed_max_kmh"],
            "distanceM": p["distance_m"],
            "ballTouches": ball_touches.get(p["id"], 0),
            "framesTracked": frames_tracked.get(p["id"], 0),
        })

    # ------------------------------------------------------------------
    # Team-level stats (movement, pressing, possession, heatmap).
    # ------------------------------------------------------------------
    from metrics import (
        compute_team_movement,
        compute_pressing_proxy,
        compute_team_heatmap,
        compute_zone_dominance,
    )

    # Per-frame, per-team instantaneous speeds aligned with frame_team_pos_m.
    frame_team_speed = {1: [], 2: []}
    for frame_num, frame_players in enumerate(tracks["players"]):
        for team in (1, 2):
            frame_team_speed[team].append([])
        for pid_str, info in frame_players.items():
            pid = int(pid_str)
            team = int(info.get("team", 0))
            if team not in (1, 2):
                continue
            frames = pid_frame_list.get(pid, [])
            if frame_num in frames:
                k = frames.index(frame_num)
                spd = player_speed_map.get(pid, [])
                if k < len(spd):
                    frame_team_speed[team][-1].append(spd[k])

    team_stats_out: Dict[str, dict] = {}
    team_heatmaps = {}
    for team in (1, 2):
        movement = compute_team_movement(
            frame_team_pos_m[team], frame_team_speed[team],
            [player_dist_map.get(pid, 0.0) for pid in (
                p["id"] for p in players if p["team"] == team)],
            config.pitch_length_m, config.pitch_width_m,
        )
        team_heat = compute_team_heatmap(
            frame_team_pos_m[team], config.pitch_length_m, config.pitch_width_m,
            config.heatmap_w_bins, config.heatmap_h_bins,
        )
        team_heatmaps[team] = team_heat
        team_stats_out[f"team{team}"] = {
            "possessionPct": team_a_pct if team == 1 else team_b_pct,
            "avgSpeedKmh": movement["avgSpeedKmh"],
            "totalDistanceM": movement["totalDistanceM"],
            "avgDistanceM": movement["avgDistanceM"],
            "highIntensityPct": movement["highIntensityPct"],
            "compactnessM": movement["compactnessM"],
            "widthM": movement["widthM"],
            "depthM": movement["depthM"],
            "zones": zones.get(f"team{team}", {}),
            "zoneDominance": compute_zone_dominance(zones),
            "heatmap": team_heat.tolist(),
        }

    # Pressing proxy uses metre-space positions (same calibrated coords as
    # per-player speed/distance / team heatmap).
    ball_pos_m = [tracks["ball"][f].get(1, {}).get("position_transformed") for f in range(len(tracks["ball"]))]
    team_player_m: List[Dict] = []
    for frame_num in range(len(tracks["players"])):
        d = {1: [], 2: []}
        for pid_str, info in tracks["players"][frame_num].items():
            team = int(info.get("team", 0))
            pos_t = info.get("position_transformed")
            if team in (1, 2) and pos_t is not None:
                d[team].append([float(pos_t[0]), float(pos_t[1])])
        team_player_m.append(d)
    pressing = compute_pressing_proxy(ball_pos_m, team_player_m, ball_possession)
    team_stats_out["team1"]["pressing"] = pressing
    team_stats_out["team2"]["pressing"] = pressing

    return {
        "players": players,
        "ball_possession_pct": {"teamA": team_a_pct, "teamB": team_b_pct},
        "heatmap": {
            "teamA": heatmap_team_a.tolist(),
            "teamB": heatmap_team_b.tolist(),
        },
        "zones": {
            "teamA": zones.get("team1", {}),
            "teamB": zones.get("team2", {}),
        },
        "meta": {
            "total_frames": meta["total_frames"],
            "analyzed_frames": meta["analyzed_frames"],
            "fps": round(meta["fps"], 1),
            "duration_s": round(meta["duration_s"], 1),
        },
        "ballControl": {"team1": team_a_pct, "team2": team_b_pct},
        "teamColors": {"team1": team_a_color, "team2": team_b_color},
        "playerStats": legacy_player_stats,
        "totalPlayers": len(players),
        "peakPlayersOnScreen": peak_players,
        "team1Players": len([p for p in players if p["team"] == 1]),
        "team2Players": len([p for p in players if p["team"] == 2]),
        "analyzedAt": __import__("time").strftime("%Y-%m-%dT%H:%M:%S"),
        "pitchLengthM": config.pitch_length_m,
        "pitchWidthM": config.pitch_width_m,
        "heatmapTeam1": heatmap_team_a.tolist(),
        "heatmapTeam2": heatmap_team_b.tolist(),
        "possessionByZone": {
            1: zones.get("team1", {}),
            2: zones.get("team2", {}),
        },
        "formations": formation_out,
        "teamStats": {
            "team1": team_stats_out["team1"],
            "team2": team_stats_out["team2"],
        },
    }
