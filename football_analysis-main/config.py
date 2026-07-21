"""Typed configuration for the football analysis engine.

All tunable parameters for reading, detecting, tracking and metric estimation
live here so the rest of the pipeline stays free of magic numbers.
"""

import os
import random
from dataclasses import dataclass, field
from pathlib import Path

MAX_ALLOWED_STRIDE: int = 3

# Fixed seed used to make the analysis pipeline reproducible run-to-run
# (Part B). Seeding numpy / torch / random so GPU inference, clustering and any
# RNG-driven step behave identically across identical inputs.
DETERMINISM_SEED: int = int(os.getenv("ANALYSIS_SEED", "12345"))


def seed_everything(seed: int = DETERMINISM_SEED) -> None:
    """Seed every RNG the pipeline relies on for reproducible runs.

    Sets seeds for ``random``, ``numpy`` and ``torch`` (CPU + CUDA), forces
    deterministic cuDNN convolution algorithms, and asks PyTorch to use
    deterministic reduction ops where available.
    """
    random.seed(seed)
    try:
        import numpy as np

        np.random.seed(seed)
    except Exception:
        pass
    try:
        import torch

        torch.manual_seed(seed)
        torch.cuda.manual_seed_all(seed)
        torch.backends.cudnn.deterministic = True
        torch.backends.cudnn.benchmark = False
        if hasattr(torch, "use_deterministic_algorithms"):
            try:
                torch.use_deterministic_algorithms(True, warn_only=True)
            except Exception:
                pass
    except Exception:
        pass


@dataclass
class AnalysisConfig:
    """Configuration for a single football analysis run.

    Units:
        imgsz: pixels (YOLO inference resolution)
        conf: detection confidence threshold (0..1)
        batch_size: frames per YOLO inference batch
        track_activation_threshold: ByteTrack new-track confidence gate (0..1)
        lost_track_buffer: frames a track may be missing before deletion
        minimum_matching_threshold: ByteTrack IoU match floor (0..1)
        min_track_length: frames a track must survive to be kept
        pitch_length_m: real pitch length along x axis (metres)
        pitch_width_m: real pitch width along y axis (metres)
        heatmap_w_bins / heatmap_h_bins: grid resolution of heatmaps
        speed_window_frames: window used to smooth per-frame speed (frames)
        ball_possession_max_distance_px: max ball-to-player distance (pixels)
    """

    model_path: str = field(
        default_factory=lambda: os.getenv("ANALYSIS_MODEL_PATH", "yolov8x.pt")
    )
    sample_stride: int = field(
        default_factory=lambda: int(os.getenv("ANALYSIS_SAMPLE_STRIDE", "1"))
    )
    imgsz: int = 1280
    conf: float = 0.2
    batch_size: int = 8
    track_activation_threshold: float = 0.25
    lost_track_buffer: int = 150
    minimum_matching_threshold: float = 0.8
    min_track_length: int = 10
    pitch_length_m: float = 23.32
    pitch_width_m: float = 68.0
    heatmap_w_bins: int = 40
    heatmap_h_bins: int = 120
    speed_window_frames: int = 5
    ball_possession_max_distance_px: float = 70.0
    # Physiological ceiling used to reject tracking jitter spikes (a single
    # mis-association can otherwise read as 100s of km/h). Elite football
    # sprints peak around 36 km/h; we cap well above that so genuine bursts are
    # kept while noise is discarded.
    max_speed_kmh: float = 45.0
    output_dir: Path = field(default_factory=lambda: Path(__file__).resolve().parent / "output")
    stubs_dir: Path = field(default_factory=lambda: Path(__file__).resolve().parent / "stubs")

    def __post_init__(self) -> None:
        """Validate the config and create output / stub directories."""
        if self.sample_stride > MAX_ALLOWED_STRIDE:
            print(
                f"[WARN] sample_stride={self.sample_stride} exceeds max "
                f"{MAX_ALLOWED_STRIDE}; clamping to {MAX_ALLOWED_STRIDE}"
            )
            self.sample_stride = MAX_ALLOWED_STRIDE

        self.output_dir = Path(self.output_dir)
        self.stubs_dir = Path(self.stubs_dir)
        self.output_dir.mkdir(parents=True, exist_ok=True)
        self.stubs_dir.mkdir(parents=True, exist_ok=True)
