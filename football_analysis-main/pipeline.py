"""Analysis orchestrator.

Coordinates reading, detection, tracking, calibration, metrics and reporting,
then writes an annotated video. Uses a two-pass streaming approach so peak
system-RAM usage stays roughly constant regardless of video length:

    Pass 1 - Detect + track: stream frames, run YOLO + ByteTrack, keep only
              lightweight track dicts in memory.
    Pass 2 - Annotate:      re-open the source video, stream frames again,
              draw annotations from the stored tracks, and write the output.
"""

import time
from typing import Callable, Dict, Optional

import cv2
import numpy as np

from aggregator import build_report
from calibration import PitchCalibrator
from config import AnalysisConfig
from detector import Detector
from metrics import compute_ball_possession
from team_classifier import TeamClassifier
from tracker import Tracker
from utils import get_center_of_bbox
from video_reader import get_video_metadata, iter_frames

PipelineProgress = Callable[[str, int, str], None]


class AnalysisPipeline:
    """End-to-end football analysis pipeline."""

    def __init__(self, config: AnalysisConfig) -> None:
        """Store the configuration for the run.

        Args:
            config: :class:`AnalysisConfig` controlling the whole pipeline.
        """
        self.config = config

    def run(
        self,
        video_path: str,
        job_id: str,
        progress_callback: Optional[PipelineProgress] = None,
    ) -> dict:
        """Run the full analysis on ``video_path``.

        Args:
            video_path: path to the source video file.
            job_id: unique id used for output naming.
            progress_callback: optional ``callback(stage, progress, message)``.

        Returns:
            Result dict (see :func:`aggregator.build_report`) augmented with
            ``outputVideo`` / ``outputVideoPath`` keys.
        """
        cfg = self.config

        def _progress(stage: str, progress: int, message: str) -> None:
            if progress_callback is not None:
                progress_callback(stage, progress, message)

        meta = get_video_metadata(video_path, cfg)
        total_frames = meta["total_frames"]
        fps = meta["fps"]
        width = meta["width"]
        height = meta["height"]
        stride = meta["stride"]
        analyzed_frames = (total_frames + stride - 1) // stride

        duration_s = total_frames / fps if fps > 0 else 0
        print(f"[{job_id}] {total_frames} total, {analyzed_frames} analyzed (stride {stride}), {width}x{height}, {fps:.1f} FPS")

        _progress("detect", 1, "Detecting players and ball (YOLO)...")
        detector = Detector(cfg)
        frame_iter = iter_frames(video_path, cfg)
        detections = detector.predict(
            (frame for _, frame in frame_iter),
            progress_callback=lambda b, t: _progress("detect", 5 + int(30 * b / max(1, t)), f"YOLO batch {b}/{t}"),
        )

        _progress("track", 35, "Tracking objects...")
        tracker = Tracker(cfg)
        frame_iter = iter_frames(video_path, cfg)
        tracks = tracker.track(
            (frame for _, frame in frame_iter),
            detections,
            read_from_stub=False,
        )
        tracker.add_positions(tracks)

        _progress("camera", 40, "Estimating camera movement...")
        from camera_movement_estimator import CameraMovementEstimator
        first_frame = next(iter_frames(video_path, cfg))[1]
        camera_movement_estimator = CameraMovementEstimator(first_frame)
        frame_iter = iter_frames(video_path, cfg)
        camera_movement_per_frame = camera_movement_estimator.get_camera_movement(
            (frame for _, frame in frame_iter), read_from_stub=False
        )
        camera_movement_estimator.add_adjust_positions_to_tracks(tracks, camera_movement_per_frame)

        _progress("calibrate", 50, "Calibrating pitch positions...")
        # Auto-calibrate from the first frame that yields a stable pitch quad;
        # fall back to uniform-scale mapping if none does.
        calibrator = PitchCalibrator(width, height, cfg, first_frame=first_frame)
        if not calibrator.used_autocalib:
            for k in range(1, 10):
                ff = next(iter_frames(video_path, cfg))[1]
                calibrator = PitchCalibrator(width, height, cfg, first_frame=ff)
                if calibrator.used_autocalib:
                    break
        calibrator.add_transformed_positions(tracks)

        _progress("interpolate", 55, "Interpolating ball positions...")
        tracks["ball"] = tracker.interpolate_ball(tracks["ball"])

        _progress("teams", 65, "Assigning teams by jersey color...")
        best_frame_idx = max(
            range(len(tracks["players"])),
            key=lambda f: len(tracks["players"][f]),
            default=0,
        )
        team_assigner = TeamClassifier()
        best_frame = next(iter_frames(video_path, cfg))[1]
        # Advance iterator to best_frame_idx
        frame_iter = iter_frames(video_path, cfg)
        for _ in range(best_frame_idx):
            next(frame_iter, None)
        best_frame = next(frame_iter, (best_frame_idx, best_frame))[1]
        team_assigner.assign_team_color(best_frame, tracks["players"][best_frame_idx])
        frame_iter = iter_frames(video_path, cfg)
        for frame_num, frame in frame_iter:
            if frame_num >= len(tracks["players"]):
                break
            for player_id, tr in tracks["players"][frame_num].items():
                team = team_assigner.get_player_team(frame, tr["bbox"], int(player_id))
                tracks["players"][frame_num][player_id]["team"] = team
                tracks["players"][frame_num][player_id]["team_color"] = team_assigner.team_colors[team]

        _progress("possession", 70, "Computing ball possession...")
        ball_positions = [tracks["ball"][f].get(1, {}).get("bbox") for f in range(len(tracks["ball"]))]
        player_positions_per_frame = []
        for f in range(len(tracks["players"])):
            d: Dict = {}
            for pid, info in tracks["players"][f].items():
                d[pid] = {"position": info.get("position"), "team": info.get("team")}
            player_positions_per_frame.append(d)
        ball_possession = compute_ball_possession(
            ball_positions, player_positions_per_frame, cfg.ball_possession_max_distance_px
        )

        # Mark ball possession on player tracks so the report can count touches.
        for f in range(len(tracks["players"])):
            possessing = int(ball_possession[f]) if f < len(ball_possession) else -1
            if possessing in (1, 2):
                for pid, info in tracks["players"][f].items():
                    if info.get("team") == possessing:
                        info["has_ball"] = True

        meta = {
            "total_frames": total_frames,
            "analyzed_frames": analyzed_frames,
            "fps": fps,
            "duration_s": duration_s,
            "sample_stride": stride,
        }

        _progress("report", 75, "Building report...")
        result = build_report(tracks, meta, team_assigner, ball_possession, cfg)

        _progress("annotate", 85, "Writing annotated video...")
        output_filename = f"analyzed_{job_id}.avi"
        output_path = str(cfg.output_dir / output_filename)
        fourcc = cv2.VideoWriter_fourcc(*"XVID")
        out = cv2.VideoWriter(output_path, fourcc, fps, (width, height))
        if not out.isOpened():
            raise RuntimeError(f"Failed to open output video writer: {output_path}")

        frame_iter = iter_frames(video_path, cfg)
        for frame_num, frame in frame_iter:
            if frame_num >= len(tracks["players"]):
                break
            annotated = frame.copy()
            for track_id, player in tracks["players"][frame_num].items():
                color = player.get("team_color", (0, 0, 255))
                annotated = tracker.draw_ellipse(annotated, player["bbox"], color, track_id)
            for _, referee in tracks["referees"][frame_num].items():
                annotated = tracker.draw_ellipse(annotated, referee["bbox"], (0, 255, 255))
            for _, ball in tracks["ball"][frame_num].items():
                annotated = tracker.draw_traingle(annotated, ball["bbox"], (0, 255, 0))
            annotated = tracker.draw_team_ball_control(annotated, frame_num, ball_possession)
            out.write(annotated)
            if stride > 1:
                for _ in range(stride - 1):
                    out.write(annotated)
        out.release()

        mp4_filename, mp4_path = save_web_mp4(
            output_path, fps, str(cfg.output_dir / f"analyzed_{job_id}.mp4"), job_id, video_path
        )

        result["outputVideo"] = mp4_filename
        result["outputVideoPath"] = mp4_path
        result["sampleStride"] = stride
        result["resolution"] = f"{width}x{height}"

        _progress("done", 100, "Analysis complete!")
        return result


def save_web_mp4(avi_path: str, fps: float, mp4_path: str, job_id: str, src_video_path: Optional[str] = None):
    """Transcode an annotated AVI to a browser-playable H.264 MP4.

    Args:
        avi_path: path to the silent annotated AVI.
        fps: output frames-per-second (frames/second).
        mp4_path: destination MP4 path.
        job_id: job id (for logging).
        src_video_path: optional source video used to mux original audio back.

    Returns:
        Tuple (mp4_filename, mp4_path) actually produced.
    """
    import base64
    import subprocess

    if not __import__("os").path.exists(avi_path):
        return __import__("os").path.basename(avi_path), avi_path

    try:
        from imageio_ffmpeg import get_ffmpeg_exe
        ffmpeg = get_ffmpeg_exe()
    except Exception:
        import shutil
        ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        return __import__("os").path.basename(avi_path), avi_path

    silent_path = str(__import__("pathlib").Path(mp4_path).parent / f"_silent_{job_id}.mp4")
    try:
        subprocess.run(
            [ffmpeg, "-y", "-i", avi_path, "-c:v", "libx264", "-pix_fmt", "yuv420p",
             "-preset", "veryfast", "-crf", "23", "-g", "48", "-keyint_min", "48",
             "-movflags", "+faststart", silent_path],
            check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
    except Exception as e:
        print(f"[{job_id}] ffmpeg transcode failed: {e}")
        return __import__("os").path.basename(avi_path), avi_path

    if src_video_path and __import__("os").path.exists(src_video_path):
        try:
            subprocess.run(
                [ffmpeg, "-y", "-i", silent_path, "-i", src_video_path,
                 "-c:v", "copy", "-c:a", "aac", "-b:a", "192k",
                 "-map", "0:v:0", "-map", "1:a:0", "-shortest", mp4_path],
                check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            )
            if __import__("os").path.exists(mp4_path) and __import__("os").path.getsize(mp4_path) > 0:
                try:
                    __import__("os").remove(silent_path)
                except Exception:
                    pass
                return __import__("os").path.basename(mp4_path), mp4_path
        except Exception as e:
            print(f"[{job_id}] audio mux failed ({e}); keeping silent video")

    try:
        __import__("os").replace(silent_path, mp4_path)
    except Exception:
        pass
    return __import__("os").path.basename(mp4_path), mp4_path
