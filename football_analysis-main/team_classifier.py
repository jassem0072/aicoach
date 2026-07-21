"""Jersey colour based team classification.

Clusters player crops into two teams by dominant jersey colour and remembers
which cluster belongs to which team id (1 or 2).
"""

import cv2
import numpy as np

from config import AnalysisConfig


class TeamClassifier:
    """Assigns tracked players to team 1 or team 2 by jersey colour."""

    def __init__(self) -> None:
        """Initialise empty team colour lookup."""
        self.team_colors: dict = {}
        self.config: AnalysisConfig | None = None

    def assign_team_color(self, frame, player_detections) -> None:
        """Determine the two team colours from ``player_detections``.

        Args:
            frame: BGR frame (numpy array).
            player_detections: list of ``{"bbox": [...] }`` dicts in pixel coords.
        """
        player_crops = []
        for player in player_detections.values():
            bbox = player["bbox"]
            x1, y1, x2, y2 = [int(v) for v in bbox]
            crop = frame[y1:y2, x1:x2]
            if crop.size == 0:
                continue
            # Downscale to keep clustering cheap.
            h, w = crop.shape[:2]
            small = crop
            if w > 40 or h > 40:
                scale = 40.0 / max(w, h)
                small = cv2.resize(crop, (int(w * scale), int(h * scale)))
            player_crops.append(small.reshape(-1, 3).astype(np.float32))

        if not player_crops:
            # Fallback colours if no crops are available.
            self.team_colors = {1: [255, 255, 255], 2: [0, 0, 0]}
            return

        pixels = np.vstack(player_crops).astype(np.float32)
        if pixels.shape[0] == 1:
            # Single cluster: assign two fixed colours (same crop) deterministically.
            c = pixels[0].astype(int).tolist()
            self.team_colors = {1: c, 2: c}
            return

        # Deterministic 2-means (Lloyd) with fixed initialisation on the two
        # extreme colours along the luminance axis. This replaces
        # cv2.kmeans(KMEANS_RANDOM_CENTERS), which is non-reproducible between
        # runs and could flip team-id assignment. Iterations are sorted by pixel
        # index so the result is fully deterministic given the same crops.
        order = np.lexsort(pixels.T)
        first = pixels[order[0]]
        last = pixels[order[-1]]
        centers = np.vstack([first, last]).astype(np.float32)

        for _ in range(20):
            # Assign each pixel to the nearest center.
            d0 = np.sum((pixels - centers[0]) ** 2, axis=1)
            d1 = np.sum((pixels - centers[1]) ** 2, axis=1)
            labels = (d1 < d0).astype(int)
            new_c = np.vstack([
                pixels[labels == 0].mean(axis=0) if np.any(labels == 0) else centers[0],
                pixels[labels == 1].mean(axis=0) if np.any(labels == 1) else centers[1],
            ]).astype(np.float32)
            if np.allclose(new_c, centers, atol=1e-3):
                centers = new_c
                break
            centers = new_c

        centers = centers.astype(int).tolist()
        # Keep the brighter centre on team 1 for stable ordering across runs.
        bright = sorted(range(2), key=lambda i: sum(centers[i]), reverse=True)
        self.team_colors = {1: centers[bright[0]], 2: centers[bright[1]]}

    def get_player_team(self, frame, bbox, player_id: int) -> int:
        """Return the team id (1 or 2) for a player's bbox.

        Args:
            frame: BGR frame (numpy array).
            bbox: pixel bounding box ``[x1, y1, x2, y2]``.
            player_id: stable track id (unused, kept for API compatibility).

        Returns:
            Team id, either 1 or 2.
        """
        x1, y1, x2, y2 = [int(v) for v in bbox]
        crop = frame[y1:y2, x1:x2]
        if crop.size == 0:
            return 1
        h, w = crop.shape[:2]
        small = crop
        if w > 40 or h > 40:
            scale = 40.0 / max(w, h)
            small = cv2.resize(crop, (int(w * scale), int(h * scale)))
        mean_color = small.reshape(-1, 3).astype(np.float32).mean(axis=0)

        c1 = np.array(self.team_colors.get(1, [255, 255, 255]), dtype=np.float32)
        c2 = np.array(self.team_colors.get(2, [0, 0, 0]), dtype=np.float32)
        d1 = float(np.linalg.norm(mean_color - c1))
        d2 = float(np.linalg.norm(mean_color - c2))
        return 1 if d1 <= d2 else 2
