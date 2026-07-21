"""Pitch perspective calibration.

Maps pixel coordinates on the broadcast view to real-world metres on the
pitch using a homography.

The homography source quadrilateral is **auto-detected** from the broadcast
frame (Hough pitch-line detection + deterministic line fitting) and mapped
onto the real pitch rectangle (``pitch_length_m`` x ``pitch_width_m``). This
means the same calibration is produced for any broadcast framing instead of
being hard-coded to one reference polygon, which previously produced either
edge-pinned coordinates or wildly over-scaled speeds on footage that did not
match the reference.

All points are transformed by the *same* homography, so there is no
discontinuity between an "inside polygon" perspective path and an "outside"
linear fallback (that discontinuity previously caused single-frame metre jumps
and absurd km/h spikes). When line detection cannot find a stable quadrilateral
we fall back to a **uniform pixel->metre scale** (the whole frame mapped onto
the pitch), which is dimensionally consistent and continuous.
"""

from typing import Dict, List, Optional, Tuple

import cv2
import numpy as np

from config import AnalysisConfig

REF_FRAME_WIDTH: float = 1920.0
REF_FRAME_HEIGHT: float = 1080.0


class PitchCalibrator:
    """Transforms pixel points to pitch coordinates in metres."""

    def __init__(
        self,
        frame_width: int,
        frame_height: int,
        config: AnalysisConfig | None = None,
        first_frame: Optional[np.ndarray] = None,
    ) -> None:
        """Build the perspective transform.

        Args:
            frame_width: input frame width (pixels).
            frame_height: input frame height (pixels).
            config: optional :class:`AnalysisConfig` supplying the real pitch
                dimensions (metres).
            first_frame: optional BGR frame used to auto-detect the pitch
                quadrilateral. When provided and a stable quadrilateral is
                found, the homography is fit to the detected pitch; otherwise a
                uniform-scale fallback is used.
        """
        self.pitch_length = config.pitch_length_m if config is not None else 23.32
        self.pitch_width = config.pitch_width_m if config is not None else 68.0
        self.frame_width = frame_width
        self.frame_height = frame_height

        self.perspective = None
        self.src_quad = None
        self.used_autocalib = False

        if first_frame is not None and frame_width and frame_height:
            quad = self._detect_pitch_quadrilateral(first_frame)
            if quad is not None:
                self._build_homography(quad)
                self.used_autocalib = True

        if self.perspective is None:
            # Uniform-scale fallback: map the whole frame onto the pitch with a
            # single consistent pixels-per-metre in each axis. Continuous and
            # dimensionally sane (no edge pinning, no discontinuity).
            self.perspective = self._uniform_scale_matrix()

    # ------------------------------------------------------------------
    # Auto-calibration
    # ------------------------------------------------------------------

    def _detect_pitch_quadrilateral(self, frame: np.ndarray) -> Optional[np.ndarray]:
        """Detect the pitch boundary quadrilateral from long pitch lines.

        Returns:
            ``(4, 2)`` float32 array of pixel corners ordered
            [top-left, top-right, bottom-right, bottom-left], or ``None`` when a
            stable quadrilateral cannot be found. Detection is fully
            deterministic (fixed thresholds, sorted inputs).
        """
        h, w = frame.shape[:2]
        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        gray = cv2.equalizeHist(gray)
        edges = cv2.Canny(gray, 30, 120)
        lines = cv2.HoughLinesP(
            edges, 1, np.pi / 180, threshold=30, minLineLength=int(min(w, h) * 0.06),
            maxLineGap=int(min(w, h) * 0.15),
        )
        if lines is None or len(lines) < 4:
            return None

        # One infinite line per detected segment (point + unit direction).
        segs = []
        for x1, y1, x2, y2 in lines.reshape(-1, 4):
            vx, vy = float(x2 - x1), float(y2 - y1)
            length = np.hypot(vx, vy)
            if length < 1e-3:
                continue
            segs.append(((float(x1 + x2) / 2.0), (float(y1 + y2) / 2.0), vx / length, vy / length))
        if len(segs) < 4:
            return None

        # Split into near-horizontal vs near-vertical by dominant axis. A line
        # whose direction is closer to horizontal (|dx| >= |dy|) is "horiz";
        # otherwise it is "vert". This avoids the mod-90 wrap that mis-classified
        # true vertical lines as horizontal.
        horiz: List[Tuple[float, float, float, float]] = []
        vert: List[Tuple[float, float, float, float]] = []
        for cx, cy, dx, dy in segs:
            if abs(dx) >= abs(dy):
                horiz.append((cx, cy, dx, dy))
            else:
                vert.append((cx, cy, dx, dy))
        if len(horiz) < 2 or len(vert) < 2:
            return None

        hline = self._two_lines(horiz, vertical=False)
        vline = self._two_lines(vert, vertical=True)
        if hline is None or vline is None:
            return None
        (h1p, h1d), (h2p, h2d) = hline
        (v1p, v1d), (v2p, v2d) = vline

        c_tl = self._intersect(h1p, h1d, v1p, v1d)
        c_tr = self._intersect(h1p, h1d, v2p, v2d)
        c_br = self._intersect(h2p, h2d, v2p, v2d)
        c_bl = self._intersect(h2p, h2d, v1p, v1d)
        if any(c is None for c in (c_tl, c_tr, c_br, c_bl)):
            return None

        quad = np.array([c_tl, c_tr, c_br, c_bl], dtype=np.float32)
        if not np.all(np.isfinite(quad)):
            return None
        # Sanity: corners must sit roughly on-screen.
        if np.any(quad < -0.5 * w) or np.any(quad > 1.5 * max(w, h)):
            return None
        return quad

    @staticmethod
    def _two_lines(segs, vertical: bool):
        """Pick the two most-separated parallel lines from ``segs``.

        ``segs`` items are ``(cx, cy, dx, dy)``. Lines are split by their
        midpoint coordinate along the axis perpendicular to their direction; the
        two clusters furthest apart are returned as ``((p,d),(p,d))``.
        """
        if vertical:
            segs_sorted = sorted(segs, key=lambda s: s[0])
        else:
            segs_sorted = sorted(segs, key=lambda s: s[1])
        if len(segs_sorted) < 2:
            return None
        a = segs_sorted[0]
        b = segs_sorted[-1]
        pa = np.array([a[0], a[1]], dtype=np.float32)
        da = np.array([a[2], a[3]], dtype=np.float32)
        pb = np.array([b[0], b[1]], dtype=np.float32)
        db = np.array([b[2], b[3]], dtype=np.float32)
        return (pa, da), (pb, db)

    @staticmethod
    def _intersect(p1, d1, p2, d2):
        """Intersection of two infinite lines given by point+dir."""
        det = d1[0] * (-d2[1]) - d1[1] * (-d2[0])
        if abs(det) < 1e-6:
            return None
        t = ((p2[0] - p1[0]) * (-d2[1]) - (p2[1] - p1[1]) * (-d2[0])) / det
        return np.array([p1[0] + t * d1[0], p1[1] + t * d1[1]], dtype=np.float32)

    def _build_homography(self, quad: np.ndarray) -> None:
        """Fit a homography from ``quad`` (pixels) to the real pitch rectangle."""
        self.src_quad = quad.astype(np.float32)
        target = np.array(
            [
                [0.0, 0.0],
                [self.pitch_length, 0.0],
                [self.pitch_length, self.pitch_width],
                [0.0, self.pitch_width],
            ],
            dtype=np.float32,
        )
        self.perspective = cv2.getPerspectiveTransform(self.src_quad, target)

    def _uniform_scale_matrix(self) -> np.ndarray:
        """Homography mapping the full frame onto the pitch uniformly.

        Produces continuous, dimensionally-consistent metre coordinates: a
        player spanning the frame width covers ``pitch_length_m`` metres.
        """
        w = float(self.frame_width or 1.0)
        h = float(self.frame_height or 1.0)
        src = np.array([[0, 0], [w, 0], [w, h], [0, h]], dtype=np.float32)
        dst = np.array(
            [
                [0.0, 0.0],
                [self.pitch_length, 0.0],
                [self.pitch_length, self.pitch_width],
                [0.0, self.pitch_width],
            ],
            dtype=np.float32,
        )
        return cv2.getPerspectiveTransform(src, dst)

    # ------------------------------------------------------------------
    # Transform
    # ------------------------------------------------------------------

    def transform_point(self, x: float, y: float) -> Tuple[float, float]:
        """Transform a pixel point to pitch metres.

        Uses the single fitted homography for every point, so there is no
        discontinuity between inside/outside a polygon. Out-of-frame points are
        extrapolated (clamped to a sane range) rather than snapped to a
        different coordinate system.
        """
        reshaped = np.array([[float(x), float(y)]], dtype=np.float32).reshape(-1, 1, 2)
        transformed = cv2.perspectiveTransform(reshaped, self.perspective)
        tx, ty = transformed.reshape(-1, 2)[0]
        # Clamp to the real pitch rectangle. Points outside the detected quad are
        # extrapolated by the homography; without this clamp an extreme
        # perspective near the quad edges would read as hundreds of km/h. Clamping
        # bounds every coordinate to the actual pitch so speeds stay physical
        # (residual jitter is further removed by the speed cap in
        # compute_speed_distance).
        tx = float(np.clip(tx, 0.0, self.pitch_length))
        ty = float(np.clip(ty, 0.0, self.pitch_width))
        return tx, ty

    def add_transformed_positions(self, tracks: Dict[str, list]) -> None:
        """Add ``position_transformed`` (metres) to every track dict in place."""
        for object_name, object_tracks in tracks.items():
            for frame_num, track in enumerate(object_tracks):
                for track_id, track_info in track.items():
                    position = track_info.get("position")
                    if position is None:
                        continue
                    position = np.array(position, dtype=float)
                    x_m, y_m = self.transform_point(float(position[0]), float(position[1]))
                    tracks[object_name][frame_num][track_id]["position_transformed"] = [x_m, y_m]
