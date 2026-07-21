"""Frame extraction from video files.

Reads a video with OpenCV. ``read_video`` keeps the legacy list-returning
signature for callers like ``main.py``. ``iter_frames`` yields frames one at a
time so the analysis pipeline can stream without holding every decoded frame
in system RAM.
"""

import gc
from typing import Iterator, Tuple

import cv2

from config import AnalysisConfig


def read_video(
    video_path: str,
    config: AnalysisConfig | None = None,
) -> Tuple[list, int, float, int, int, int]:
    """Read frames from ``video_path`` into a list (legacy API).

    Args:
        video_path: Path to the source video file.
        config: Optional :class:`AnalysisConfig`. When provided its
            ``sample_stride`` is used; otherwise stride 1.

    Returns:
        Tuple of (frames, stride, fps, width, height, total_frames) where:
            frames: list of decoded BGR frames (one per sampled index)
            stride: frame sampling stride (sampling every ``stride``-th frame)
            fps: video frames-per-second (frames/second)
            width: frame width (pixels)
            height: frame height (pixels)
            total_frames: total frame count in the source video (frames)
    """
    stride = config.sample_stride if config is not None else 1
    if stride > 1:
        print(f"[WARN] Sampling every {stride}-th frame (reduced temporal resolution).")

    with cv2.VideoCapture(video_path) as cap:
        if not cap.isOpened():
            raise ValueError(f"Could not open video: {video_path}")

        total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
        fps = float(cap.get(cv2.CAP_PROP_FPS) or 24.0)
        width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
        height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)

        frames: list = []
        frame_idx = 0
        while True:
            ret, frame = cap.read()
            if not ret:
                break
            if frame_idx % stride == 0:
                frames.append(frame)
            frame_idx += 1

    return frames, stride, fps, width, height, total_frames


def iter_frames(
    video_path: str,
    config: AnalysisConfig | None = None,
) -> Iterator[Tuple[int, "numpy.ndarray"]]:
    """Yield ``(frame_idx, frame)`` tuples without storing all frames in RAM.

    Args:
        video_path: Path to the source video file.
        config: Optional :class:`AnalysisConfig`. When provided its
            ``sample_stride`` is used; otherwise stride 1.
    """
    stride = config.sample_stride if config is not None else 1
    if stride > 1:
        print(f"[WARN] Streaming every {stride}-th frame (reduced temporal resolution).")

    with cv2.VideoCapture(video_path) as cap:
        if not cap.isOpened():
            raise ValueError(f"Could not open video: {video_path}")

        frame_idx = 0
        while True:
            ret, frame = cap.read()
            if not ret:
                break
            if frame_idx % stride == 0:
                yield frame_idx // stride, frame
            frame_idx += 1


def get_video_metadata(video_path: str, config: AnalysisConfig | None = None) -> dict:
    """Return video metadata without decoding frames.

    Args:
        video_path: Path to the source video file.
        config: Optional :class:`AnalysisConfig`.

    Returns:
        Dict with ``total_frames``, ``fps``, ``width``, ``height``, ``stride``.
    """
    stride = config.sample_stride if config is not None else 1
    with cv2.VideoCapture(video_path) as cap:
        if not cap.isOpened():
            raise ValueError(f"Could not open video: {video_path}")

        total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
        fps = float(cap.get(cv2.CAP_PROP_FPS) or 24.0)
        width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
        height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)

    return {
        "total_frames": total_frames,
        "fps": fps,
        "width": width,
        "height": height,
        "stride": stride,
    }
