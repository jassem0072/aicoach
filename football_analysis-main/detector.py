"""YOLO detection wrapper.

Thin layer over ``ultralytics.YOLO`` that batches frames and reports progress.
Accepts any iterable of frames so callers can stream instead of materializing
the entire video in a list. Returns lightweight detection dicts to keep peak
memory usage bounded.
"""

from typing import Any, Callable, Dict, Iterable, List, Optional

import numpy as np
import torch
from ultralytics import YOLO

from config import AnalysisConfig

ProgressCallback = Callable[[int, int], None]


class LiteDetection:
    """Lightweight wrapper around per-frame detection data.

    Stores only the arrays needed downstream and exposes the same
    ``names`` attribute the legacy ultralytics ``Results`` object had.
    """

    __slots__ = ("boxes", "scores", "class_ids", "class_names")

    def __init__(self, boxes: np.ndarray, scores: np.ndarray, class_ids: np.ndarray, class_names: Dict[int, str]) -> None:
        self.boxes = boxes
        self.scores = scores
        self.class_ids = class_ids
        self.class_names = class_names

    @property
    def names(self) -> Dict[int, str]:
        return self.class_names


class Detector:
    """Runs batched YOLO inference over a sequence of frames."""

    def __init__(self, config: AnalysisConfig) -> None:
        """Load the YOLO model and resolve the compute device.

        Args:
            config: :class:`AnalysisConfig` controlling model path / inference
                resolution / confidence / batch size.
        """
        self.config = config
        self.device = "cuda" if torch.cuda.is_available() else "cpu"
        print(f"[Detector] Using device: {self.device}")
        self.model = YOLO(config.model_path)

    def predict(
        self,
        frames: Iterable,
        progress_callback: Optional[ProgressCallback] = None,
    ) -> List[LiteDetection]:
        """Run inference on ``frames`` in batches.

        Args:
            frames: iterable of BGR frames (numpy arrays). Can be a list or
                any generator/iterator.
            progress_callback: optional ``callback(batch_idx, total_batches)``.

        Returns:
            List of :class:`LiteDetection` objects, one per frame.
        """
        batch_size = self.config.batch_size
        buffer: list = []
        detections: List[LiteDetection] = []
        batch_idx = 0
        class_names: Dict[int, str] = {}

        for frame in frames:
            buffer.append(frame)
            if len(buffer) == batch_size:
                batch_idx += 1
                results = self.model.predict(
                    buffer,
                    conf=self.config.conf,
                    imgsz=self.config.imgsz,
                    verbose=False,
                    device=self.device,
                )
                for r in results:
                    if not class_names and hasattr(r, "names") and r.names:
                        class_names = dict(r.names)
                    detections.append(
                        LiteDetection(
                            boxes=np.asarray(r.boxes.xyxy.cpu().numpy() if hasattr(r.boxes, "xyxy") else r.boxes, dtype=np.float32),
                            scores=np.asarray(r.boxes.conf.cpu().numpy() if hasattr(r.boxes, "conf") else [], dtype=np.float32),
                            class_ids=np.asarray(r.boxes.cls.cpu().numpy() if hasattr(r.boxes, "cls") else [], dtype=np.int64),
                            class_names=class_names,
                        )
                    )
                if progress_callback is not None:
                    progress_callback(batch_idx, max(1, batch_idx))
                buffer.clear()

        if buffer:
            batch_idx += 1
            results = self.model.predict(
                buffer,
                conf=self.config.conf,
                imgsz=self.config.imgsz,
                verbose=False,
                device=self.device,
            )
            for r in results:
                if not class_names and hasattr(r, "names") and r.names:
                    class_names = dict(r.names)
                detections.append(
                    LiteDetection(
                        boxes=np.asarray(r.boxes.xyxy.cpu().numpy() if hasattr(r.boxes, "xyxy") else r.boxes, dtype=np.float32),
                        scores=np.asarray(r.boxes.conf.cpu().numpy() if hasattr(r.boxes, "conf") else [], dtype=np.float32),
                        class_ids=np.asarray(r.boxes.cls.cpu().numpy() if hasattr(r.boxes, "cls") else [], dtype=np.int64),
                        class_names=class_names,
                    )
                )
            if progress_callback is not None:
                progress_callback(batch_idx, max(1, batch_idx))

        return detections
