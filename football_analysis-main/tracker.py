"""Multi-object tracker wrapper.

Wraps ``supervision.ByteTrack`` with the same detection/tracking pipeline as the
legacy ``trackers/tracker.py`` but exposes a configuration-driven API and richer
drawing helpers. The drawing routines below are kept verbatim from the legacy
implementation to preserve the visual output of the annotated video.
"""

import os
import pickle
from typing import Callable, List, Optional

import cv2
import numpy as np
import pandas as pd
import supervision as sv
import torch
from ultralytics import YOLO

from config import AnalysisConfig
from utils import get_center_of_bbox, get_bbox_width, get_foot_position

ProgressCallback = Callable[[int, int], None]


class Tracker:
    """Detection + ByteTrack multi-object tracker."""

    def __init__(self, config: AnalysisConfig) -> None:
        """Configure ByteTrack from ``config``.

        Args:
            config: :class:`AnalysisConfig` controlling tracking params.
        """
        self.config = config
        self.tracker = sv.ByteTrack(
            track_activation_threshold=config.track_activation_threshold,
            lost_track_buffer=config.lost_track_buffer,
            minimum_matching_threshold=config.minimum_matching_threshold,
            frame_rate=30,
        )
        self.min_track_length = config.min_track_length

    def _resolve_class_ids(self, cls_names):
        cls_names_inv = {v: k for k, v in cls_names.items()}

        player_class_ids = set()
        for class_name in ("player", "person"):
            if class_name in cls_names_inv:
                player_class_ids.add(cls_names_inv[class_name])

        referee_class_ids = set()
        if "referee" in cls_names_inv:
            referee_class_ids.add(cls_names_inv["referee"])

        ball_class_ids = set()
        for class_name in ("ball", "sports ball"):
            if class_name in cls_names_inv:
                ball_class_ids.add(cls_names_inv[class_name])

        goalkeeper_class_id = cls_names_inv.get("goalkeeper")

        return cls_names_inv, player_class_ids, referee_class_ids, ball_class_ids, goalkeeper_class_id

    def _on_pitch_mask(self, det, frame, player_class_ids) -> np.ndarray:
        """Boolean mask of on-pitch player detections.

        Returns:
            numpy bool array, True for detections that look like players on grass.
        """
        n = len(det)
        if n == 0:
            return np.zeros(0, dtype=bool)

        h, w = frame.shape[:2]
        x1, y1, x2, y2 = det.xyxy[:, 0], det.xyxy[:, 1], det.xyxy[:, 2], det.xyxy[:, 3]
        cx = np.clip(((x1 + x2) / 2.0).astype(int), 0, w - 1)
        cyc = np.clip(((y1 + y2) / 2.0).astype(int), 0, h - 1)
        fy = np.clip((y2 - 3).astype(int), 0, h - 1)
        my = np.clip(((y1 + y2) / 2.0).astype(int), 0, h - 1)

        foot_w = np.clip(((x2 - x1) * 0.18).astype(int), 1, 30)
        fxL = np.clip(cx - foot_w, 0, w - 1)
        fxR = np.clip(cx + foot_w, 0, w - 1)

        green_thr = int(os.getenv("ANALYSIS_PITCH_GREEN", "40"))

        def grass(yy, xx):
            c = frame[yy, xx].astype(int)
            g = c[:, 1]
            return (g > c[:, 0] + 8) & (g > c[:, 2] + 8) & (g > green_thr)

        green = grass(fy, cx) | grass(fy, fxL) | grass(fy, fxR) | grass(my, cx)

        roi = os.getenv("ANALYSIS_PITCH_ROI")
        if roi:
            try:
                rx1, ry1, rx2, ry2 = [float(v) for v in roi.split(",")]
                nx, ny = cx / w, cyc / h
                green = green & (nx >= rx1) & (nx <= rx2) & (ny >= ry1) & (ny <= ry2)
            except (ValueError, TypeError):
                pass

        is_player = np.array([cid in player_class_ids for cid in det.class_id])
        return green & is_player

    def track_frame(self, frame, detection, frame_num: int, tracks: dict) -> None:
        """Process a single frame/detection pair and update ``tracks`` in place.

        Args:
            frame: BGR frame (numpy array).
            detection: ultralytics Results object for this frame.
            frame_num: zero-based frame index.
            tracks: mutable dict with keys "players", "referees", "ball".
        """
        cls_names = detection.names
        cls_names_inv, player_class_ids, referee_class_ids, ball_class_ids, goalkeeper_class_id = self._resolve_class_ids(cls_names)

        detection_supervision = sv.Detections.from_ultralytics(detection)

        for object_ind, class_id in enumerate(detection_supervision.class_id):
            if goalkeeper_class_id is not None and cls_names[class_id] == "goalkeeper":
                if "player" in cls_names_inv:
                    detection_supervision.class_id[object_ind] = cls_names_inv["player"]
                elif "person" in cls_names_inv:
                    detection_supervision.class_id[object_ind] = cls_names_inv["person"]

        tracking_det = detection_supervision
        if os.getenv("ANALYSIS_PITCH_FILTER", "1") not in ("0", "false", "no"):
            keep = self._on_pitch_mask(detection_supervision, frame, player_class_ids)
            tracking_det = detection_supervision[keep]

        detection_with_tracks = self.tracker.update_with_detections(tracking_det)

        tracks["players"].append({})
        tracks["referees"].append({})
        tracks["ball"].append({})

        for frame_detection in detection_with_tracks:
            bbox = frame_detection[0].tolist()
            cls_id = frame_detection[3]
            track_id = frame_detection[4]

            if cls_id in player_class_ids:
                tracks["players"][frame_num][track_id] = {"bbox": bbox}

            if cls_id in referee_class_ids:
                tracks["referees"][frame_num][track_id] = {"bbox": bbox}

        for frame_detection in detection_supervision:
            bbox = frame_detection[0].tolist()
            cls_id = frame_detection[3]

            if cls_id in ball_class_ids:
                tracks["ball"][frame_num][1] = {"bbox": bbox}

    def track(self, frames, detections: list, read_from_stub: bool = False, stub_path: Optional[str] = None) -> dict:
        """Run detection per frame and produce tracked objects.

        Args:
            frames: list or iterable of BGR frames. If an iterable, it is
                consumed left-to-right in step with ``detections``.
            detections: list of :class:`LiteDetection` objects (one per frame).
            read_from_stub: load precomputed tracks from ``stub_path`` if present.
            stub_path: path to pickle stub for caching tracks.

        Returns:
            Dict with keys "players", "referees", "ball" mapping frame index to
            ``{track_id: {"bbox": [...]}}``.
        """
        if read_from_stub and stub_path is not None and os.path.exists(stub_path):
            with open(stub_path, "rb") as f:
                return pickle.load(f)

        frames_iter = iter(frames) if not hasattr(frames, '__next__') else frames

        tracks = {"players": [], "referees": [], "ball": []}

        for frame_num, detection in enumerate(detections):
            frame = next(frames_iter)
            cls_names = detection.names
            cls_names_inv, player_class_ids, referee_class_ids, ball_class_ids, goalkeeper_class_id = self._resolve_class_ids(cls_names)

            detection_supervision = sv.Detections(
                xyxy=detection.boxes,
                confidence=detection.scores,
                class_id=detection.class_ids,
            )

            for object_ind, class_id in enumerate(detection_supervision.class_id):
                if goalkeeper_class_id is not None and cls_names[class_id] == "goalkeeper":
                    if "player" in cls_names_inv:
                        detection_supervision.class_id[object_ind] = cls_names_inv["player"]
                    elif "person" in cls_names_inv:
                        detection_supervision.class_id[object_ind] = cls_names_inv["person"]

            tracking_det = detection_supervision
            if os.getenv("ANALYSIS_PITCH_FILTER", "1") not in ("0", "false", "no"):
                keep = self._on_pitch_mask(detection_supervision, frame, player_class_ids)
                tracking_det = detection_supervision[keep]

            detection_with_tracks = self.tracker.update_with_detections(tracking_det)

            tracks["players"].append({})
            tracks["referees"].append({})
            tracks["ball"].append({})

            for frame_detection in detection_with_tracks:
                bbox = frame_detection[0].tolist()
                cls_id = frame_detection[3]
                track_id = frame_detection[4]

                if cls_id in player_class_ids:
                    tracks["players"][frame_num][track_id] = {"bbox": bbox}

                if cls_id in referee_class_ids:
                    tracks["referees"][frame_num][track_id] = {"bbox": bbox}

            for frame_detection in detection_supervision:
                bbox = frame_detection[0].tolist()
                cls_id = frame_detection[3]

                if cls_id in ball_class_ids:
                    tracks["ball"][frame_num][1] = {"bbox": bbox}

        if stub_path is not None:
            with open(stub_path, "wb") as f:
                pickle.dump(tracks, f)

        for object_name in ("players", "referees"):
            track_lengths: dict = {}
            for frame_num, frame_tracks in enumerate(tracks[object_name]):
                for track_id in list(frame_tracks.keys()):
                    track_lengths[track_id] = track_lengths.get(track_id, 0) + 1
            for frame_num, frame_tracks in enumerate(tracks[object_name]):
                for track_id in list(frame_tracks.keys()):
                    if track_lengths.get(track_id, 0) < self.min_track_length:
                        del tracks[object_name][frame_num][track_id]

        return tracks

    def add_positions(self, tracks: dict) -> None:
        """Add a ``position`` field (foot for players, centre for ball) to tracks."""
        for object_name, object_tracks in tracks.items():
            for frame_num, track in enumerate(object_tracks):
                for track_id, track_info in track.items():
                    bbox = track_info["bbox"]
                    if object_name == "ball":
                        position = get_center_of_bbox(bbox)
                    else:
                        position = get_foot_position(bbox)
                    tracks[object_name][frame_num][track_id]["position"] = position

    def interpolate_ball(self, ball_positions: list) -> list:
        """Linearly interpolate missing ball bbox detections.

        Args:
            ball_positions: list of ``{1: {"bbox": [...]}}`` dicts per frame.

        Returns:
            Same-shaped list with interpolated / back-filled ball bboxes.
        """
        bboxes = [x.get(1, {}).get("bbox", []) for x in ball_positions]
        df_ball = pd.DataFrame(bboxes, columns=["x1", "y1", "x2", "y2"])
        df_ball = df_ball.interpolate().bfill()
        return [{1: {"bbox": row}} for row in df_ball.to_numpy().tolist()]

    def draw_ellipse(self, frame, bbox, color, track_id=None):
        y2 = int(bbox[3])
        x_center, _ = get_center_of_bbox(bbox)
        width = get_bbox_width(bbox)

        cv2.ellipse(
            frame,
            center=(x_center, y2),
            axes=(int(width), int(0.35 * width)),
            angle=0.0,
            startAngle=-45,
            endAngle=235,
            color=color,
            thickness=2,
            lineType=cv2.LINE_4,
        )

        rectangle_width = 40
        rectangle_height = 20
        x1_rect = x_center - rectangle_width // 2
        x2_rect = x_center + rectangle_width // 2
        y1_rect = (y2 - rectangle_height // 2) + 15
        y2_rect = (y2 + rectangle_height // 2) + 15

        if track_id is not None:
            cv2.rectangle(
                frame,
                (int(x1_rect), int(y1_rect)),
                (int(x2_rect), int(y2_rect)),
                color,
                cv2.FILLED,
            )

            x1_text = x1_rect + 12
            if track_id > 99:
                x1_text -= 10

            cv2.putText(
                frame,
                f"{track_id}",
                (int(x1_text), int(y1_rect + 15)),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.6,
                (0, 0, 0),
                2,
            )

        return frame

    def draw_traingle(self, frame, bbox, color):
        y = int(bbox[1])
        x, _ = get_center_of_bbox(bbox)

        triangle_points = np.array(
            [
                [x, y],
                [x - 10, y - 20],
                [x + 10, y - 20],
            ]
        )
        cv2.drawContours(frame, [triangle_points], 0, color, cv2.FILLED)
        cv2.drawContours(frame, [triangle_points], 0, (0, 0, 0), 2)

        return frame

    def draw_team_ball_control(self, frame, frame_num, team_ball_control):
        overlay = frame.copy()
        cv2.rectangle(overlay, (1350, 850), (1900, 970), (255, 255, 255), -1)
        alpha = 0.4
        cv2.addWeighted(overlay, alpha, frame, 1 - alpha, 0, frame)

        team_ball_control_till_frame = team_ball_control[: frame_num + 1]
        team_1_num_frames = team_ball_control_till_frame[team_ball_control_till_frame == 1].shape[0]
        team_2_num_frames = team_ball_control_till_frame[team_ball_control_till_frame == 2].shape[0]
        total = team_1_num_frames + team_2_num_frames
        if total > 0:
            team_1 = team_1_num_frames / total
            team_2 = team_2_num_frames / total
        else:
            team_1 = 0.0
            team_2 = 0.0

        cv2.putText(frame, f"Team 1 Ball Control: {team_1 * 100:.2f}%", (1400, 900), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 0, 0), 3)
        cv2.putText(frame, f"Team 2 Ball Control: {team_2 * 100:.2f}%", (1400, 950), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 0, 0), 3)

        return frame

    def draw_annotations(self, video_frames, tracks, team_ball_control):
        output_video_frames = []
        for frame_num, frame in enumerate(video_frames):
            frame = frame.copy()

            player_dict = tracks["players"][frame_num]
            ball_dict = tracks["ball"][frame_num]
            referee_dict = tracks["referees"][frame_num]

            for track_id, player in player_dict.items():
                color = player.get("team_color", (0, 0, 255))
                frame = self.draw_ellipse(frame, player["bbox"], color, track_id)

                if player.get("has_ball", False):
                    frame = self.draw_traingle(frame, player["bbox"], (0, 0, 255))

            for _, referee in referee_dict.items():
                frame = self.draw_ellipse(frame, referee["bbox"], (0, 255, 255))

            for _, ball in ball_dict.items():
                frame = self.draw_traingle(frame, ball["bbox"], (0, 255, 0))

            frame = self.draw_team_ball_control(frame, frame_num, team_ball_control)

            output_video_frames.append(frame)

        return output_video_frames
