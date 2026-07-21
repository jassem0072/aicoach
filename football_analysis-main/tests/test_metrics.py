"""Unit tests for the metric functions."""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from metrics import compute_speed_distance, compute_zones


def test_compute_speed_distance_straight_line():
    # 11 points, 1 metre apart along x, in metres.
    traj = [(float(i), 0.0) for i in range(11)]
    fps = 10.0
    stride = 1
    speeds, distances, total = compute_speed_distance(traj, fps, stride, window_frames=1)

    # Distance between consecutive points is 1 m.
    assert distances[0] == 0.0
    for d in distances[1:]:
        assert abs(d - 1.0) < 1e-6

    # Speed = 1 m per (1/10 s) = 10 m/s = 36 km/h.
    expected_kmh = 36.0
    for s in speeds[1:]:
        assert abs(s - expected_kmh) < 1e-6

    assert abs(total - 10.0) < 1e-6


def test_compute_zones_known_positions():
    # Team 1 sits only in the defensive third (x near 0), team 2 in attacking.
    pitch_length = 30.0
    positions = [
        {
            1: {"position_transformed": [1.0, 10.0], "team": 1},
            2: {"position_transformed": [28.0, 50.0], "team": 2},
        }
    ]
    zones = compute_zones(positions, pitch_length)
    assert zones["team1"]["defensive"] == 100.0
    assert zones["team1"]["middle"] == 0.0
    assert zones["team1"]["attacking"] == 0.0
    assert zones["team2"]["attacking"] == 100.0
    assert zones["team2"]["defensive"] == 0.0
