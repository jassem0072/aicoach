"""Unit tests for pitch calibration (homography transform)."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from calibration import PitchCalibrator
from config import AnalysisConfig


def test_transform_point_known_pixel_mapping():
    calibrator = PitchCalibrator(1920, 1080)
    # Corner (110, 1035) maps to pitch (0, 68) under the default polygon.
    x, y = calibrator.transform_point(110, 1035)
    assert abs(x - 0.0) < 1e-3
    assert abs(y - 68.0) < 1e-3


def test_linear_fallback_out_of_polygon():
    calibrator = PitchCalibrator(1920, 1080)
    # A point well outside the pitch polygon uses the linear fallback, which
    # clamps to bounds and scales pixel coords to pitch dims.
    x, y = calibrator.transform_point(-500, -500)
    assert x >= 0.0
    assert y >= 0.0
    # At the clamped origin the linear fallback yields (0, 0).
    assert abs(x) < 1e-6
    assert abs(y) < 1e-6

    # A point beyond the bottom-right still clamps within pitch bounds.
    x2, y2 = calibrator.transform_point(5000, 5000)
    assert x2 <= calibrator.pitch_length + 1e-6
    assert y2 <= calibrator.pitch_width + 1e-6
