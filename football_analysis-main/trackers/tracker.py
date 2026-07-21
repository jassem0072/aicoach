from ultralytics import YOLO
import supervision as sv
import pickle
import os
import numpy as np
import pandas as pd
import cv2
import sys 
sys.path.append('../')
from utils import get_center_of_bbox, get_bbox_width, get_foot_position


class Tracker:
    def __init__(self, model_path, progress_callback=None):
        # Force CUDA if available
        import torch; self.device = 'cuda' if torch.cuda.is_available() else 'cpu'
        print(f"[Tracker] Using device: {self.device}")
        self.model = YOLO(model_path)
        self.progress_callback = progress_callback
        # ByteTrack defaults. Relaxed matching + buffer so all ~22 players are
        # tracked across occlusions. track_activation_threshold is raised to
        # 0.25 so only reasonably confident detections become persistent tracks;
        # this prevents the thousands of brief spectator/staff detections from
        # inflating the unique player count to 500+.
        self.tracker = sv.ByteTrack(
            track_activation_threshold=float(os.getenv("ANALYSIS_TRACK_ACTIVATION", "0.25")),
            lost_track_buffer=int(os.getenv("ANALYSIS_TRACK_BUFFER", "150")),
            minimum_matching_threshold=float(os.getenv("ANALYSIS_TRACK_MATCH", "0.8")),
            frame_rate=30,
        )
        # Minimum number of frames a track must survive to be kept. This drops
        # one-off detections (e.g. a passerby in the stands) that would otherwise
        # inflate the unique player count.
        self.min_track_length = int(os.getenv("ANALYSIS_MIN_TRACK_LEN", "10"))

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

    def add_position_to_tracks(self, tracks):
        for object, object_tracks in tracks.items():
            for frame_num, track in enumerate(object_tracks):
                for track_id, track_info in track.items():
                    bbox = track_info['bbox']
                    if object == 'ball':
                        position = get_center_of_bbox(bbox)
                    else:
                        position = get_foot_position(bbox)
                    tracks[object][frame_num][track_id]['position'] = position

    def interpolate_ball_positions(self, ball_positions):
        ball_positions = [x.get(1, {}).get('bbox', []) for x in ball_positions]
        df_ball_positions = pd.DataFrame(ball_positions, columns=['x1', 'y1', 'x2', 'y2'])

        # Interpolate missing values
        df_ball_positions = df_ball_positions.interpolate()
        df_ball_positions = df_ball_positions.bfill()

        ball_positions = [{1: {"bbox": x}} for x in df_ball_positions.to_numpy().tolist()]

        return ball_positions

    def detect_frames(self, frames):
        # A larger inference resolution greatly improves detection of the many
        # small player boxes on a wide football pitch. All tunable via env vars.
        imgsz = int(os.getenv("ANALYSIS_IMGSZ", "1280"))
        conf = float(os.getenv("ANALYSIS_CONF", "0.2"))
        batch_size = int(os.getenv("ANALYSIS_BATCH", "8"))
        detections = []
        total_batches = max(1, (len(frames) + batch_size - 1) // batch_size)
        for i in range(0, len(frames), batch_size):
            detections_batch = self.model.predict(
                frames[i:i + batch_size], conf=conf, imgsz=imgsz, verbose=False, device=self.device
            )
            detections += detections_batch
            if self.progress_callback:
                batch_idx = i // batch_size + 1
                self.progress_callback(batch_idx, total_batches)
        return detections

    def _on_pitch_mask(self, det, frame, player_class_ids):
        """Boolean mask of detections that are on the playing pitch.

        Used to ignore the thousands of spectators in the stands AND the
        substitutes / coaches / staff on the grass outside the two team
        formations, so we count the ~22 players + referee. We sample the feet
        and the vertical middle of each bbox and require at least one to look
        like grass, then optionally keep only those inside a normalized pitch
        rectangle (ANALYSIS_PITCH_ROI) that bounds the playing "cadre".
        """
        n = len(det)
        if n == 0:
            return np.zeros(0, dtype=bool)

        h, w = frame.shape[:2]
        x1, y1, x2, y2 = det.xyxy[:, 0], det.xyxy[:, 1], det.xyxy[:, 2], det.xyxy[:, 3]
        cx = np.clip(((x1 + x2) / 2.0).astype(int), 0, w - 1)
        cyc = np.clip(((y1 + y2) / 2.0).astype(int), 0, h - 1)   # centre (for ROI)
        fy = np.clip((y2 - 3).astype(int), 0, h - 1)            # feet
        my = np.clip(((y1 + y2) / 2.0).astype(int), 0, h - 1)   # middle

        # Sample the feet at the centre and a little to each side: a player's
        # exact foot pixel can land on a white line / shadow and read non-green,
        # which would wrongly drop a real on-pitch player. Sampling a small
        # neighbourhood around the feet avoids that.
        foot_w = np.clip(((x2 - x1) * 0.18).astype(int), 1, 30)
        fxL = np.clip(cx - foot_w, 0, w - 1)
        fxR = np.clip(cx + foot_w, 0, w - 1)

        # Relaxed grass test: green channel clearly dominates red & blue and is
        # above a low brightness floor. The strict `g > r && g > b && >60` used
        # to discard players standing on bright mown stripes / shadows.
        green_thr = int(os.getenv("ANALYSIS_PITCH_GREEN", "40"))

        def grass(yy, xx):
            c = frame[yy, xx].astype(int)
            g = c[:, 1]
            return (g > c[:, 0] + 8) & (g > c[:, 2] + 8) & (g > green_thr)

        green = grass(fy, cx) | grass(fy, fxL) | grass(fy, fxR) | grass(my, cx)

        # Optional normalized pitch rectangle "x1,y1,x2,y2" (0..1) to restrict
        # to the playing formation and exclude sideline staff. Checked on the
        # bbox centre.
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

    def get_object_tracks(self, frames, read_from_stub=False, stub_path=None):
        
        if read_from_stub and stub_path is not None and os.path.exists(stub_path):
            with open(stub_path,'rb') as f:
                tracks = pickle.load(f)
            return tracks

        detections = self.detect_frames(frames)

        tracks={
            "players":[],
            "referees":[],
            "ball":[]
        }

        for frame_num, detection in enumerate(detections):
            cls_names = detection.names
            cls_names_inv, player_class_ids, referee_class_ids, ball_class_ids, goalkeeper_class_id = self._resolve_class_ids(cls_names)

            # Covert to supervision Detection format
            detection_supervision = sv.Detections.from_ultralytics(detection)

            # Convert GoalKeeper to player object
            for object_ind , class_id in enumerate(detection_supervision.class_id):
                if goalkeeper_class_id is not None and cls_names[class_id] == "goalkeeper":
                    if "player" in cls_names_inv:
                        detection_supervision.class_id[object_ind] = cls_names_inv["player"]
                    elif "person" in cls_names_inv:
                        detection_supervision.class_id[object_ind] = cls_names_inv["person"]

            # Restrict player tracking to the green pitch so we count the ~22
            # players + referee instead of every spectator in the stands.
            tracking_det = detection_supervision
            if os.getenv("ANALYSIS_PITCH_FILTER", "1") not in ("0", "false", "no"):
                frame = frames[frame_num]
                keep = self._on_pitch_mask(detection_supervision, frame, player_class_ids)
                tracking_det = detection_supervision[keep]

            # Track Objects
            detection_with_tracks = self.tracker.update_with_detections(tracking_det)

            tracks["players"].append({})
            tracks["referees"].append({})
            tracks["ball"].append({})

            for frame_detection in detection_with_tracks:
                bbox = frame_detection[0].tolist()
                cls_id = frame_detection[3]
                track_id = frame_detection[4]

                if cls_id in player_class_ids:
                    tracks["players"][frame_num][track_id] = {"bbox":bbox}
                
                if cls_id in referee_class_ids:
                    tracks["referees"][frame_num][track_id] = {"bbox":bbox}
            
            for frame_detection in detection_supervision:
                bbox = frame_detection[0].tolist()
                cls_id = frame_detection[3]

                if cls_id in ball_class_ids:
                    tracks["ball"][frame_num][1] = {"bbox":bbox}

        if stub_path is not None:
            with open(stub_path,'wb') as f:
                pickle.dump(tracks,f)

        # Drop short-lived tracks (usually false positives / spectators) so the
        # unique player count reflects real on-pitch people (~22-30) instead of
        # every brief detection.
        for object_name in ("players", "referees"):
            track_lengths = {}
            for frame_num, frame_tracks in enumerate(tracks[object_name]):
                for track_id in list(frame_tracks.keys()):
                    track_lengths[track_id] = track_lengths.get(track_id, 0) + 1
            for frame_num, frame_tracks in enumerate(tracks[object_name]):
                for track_id in list(frame_tracks.keys()):
                    if track_lengths.get(track_id, 0) < self.min_track_length:
                        del tracks[object_name][frame_num][track_id]

        return tracks
    
    def draw_ellipse(self,frame,bbox,color,track_id=None):
        y2 = int(bbox[3])
        x_center, _ = get_center_of_bbox(bbox)
        width = get_bbox_width(bbox)

        cv2.ellipse(
            frame,
            center=(x_center,y2),
            axes=(int(width), int(0.35*width)),
            angle=0.0,
            startAngle=-45,
            endAngle=235,
            color = color,
            thickness=2,
            lineType=cv2.LINE_4
        )

        rectangle_width = 40
        rectangle_height=20
        x1_rect = x_center - rectangle_width//2
        x2_rect = x_center + rectangle_width//2
        y1_rect = (y2- rectangle_height//2) +15
        y2_rect = (y2+ rectangle_height//2) +15

        if track_id is not None:
            cv2.rectangle(frame,
                          (int(x1_rect),int(y1_rect) ),
                          (int(x2_rect),int(y2_rect)),
                          color,
                          cv2.FILLED)
            
            x1_text = x1_rect+12
            if track_id > 99:
                x1_text -=10
            
            cv2.putText(
                frame,
                f"{track_id}",
                (int(x1_text),int(y1_rect+15)),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.6,
                (0,0,0),
                2
            )

        return frame

    def draw_traingle(self,frame,bbox,color):
        y= int(bbox[1])
        x,_ = get_center_of_bbox(bbox)

        triangle_points = np.array([
            [x,y],
            [x-10,y-20],
            [x+10,y-20],
        ])
        cv2.drawContours(frame, [triangle_points],0,color, cv2.FILLED)
        cv2.drawContours(frame, [triangle_points],0,(0,0,0), 2)

        return frame

    def draw_team_ball_control(self,frame,frame_num,team_ball_control):
        # Draw a semi-transparent rectaggle 
        overlay = frame.copy()
        cv2.rectangle(overlay, (1350, 850), (1900,970), (255,255,255), -1 )
        alpha = 0.4
        cv2.addWeighted(overlay, alpha, frame, 1 - alpha, 0, frame)

        team_ball_control_till_frame = team_ball_control[:frame_num+1]
        # Get the number of time each team had ball control
        team_1_num_frames = team_ball_control_till_frame[team_ball_control_till_frame==1].shape[0]
        team_2_num_frames = team_ball_control_till_frame[team_ball_control_till_frame==2].shape[0]
        team_1 = team_1_num_frames/(team_1_num_frames+team_2_num_frames)
        team_2 = team_2_num_frames/(team_1_num_frames+team_2_num_frames)

        cv2.putText(frame, f"Team 1 Ball Control: {team_1*100:.2f}%",(1400,900), cv2.FONT_HERSHEY_SIMPLEX, 1, (0,0,0), 3)
        cv2.putText(frame, f"Team 2 Ball Control: {team_2*100:.2f}%",(1400,950), cv2.FONT_HERSHEY_SIMPLEX, 1, (0,0,0), 3)

        return frame

    def draw_annotations(self,video_frames, tracks,team_ball_control):
        output_video_frames= []
        for frame_num, frame in enumerate(video_frames):
            frame = frame.copy()

            player_dict = tracks["players"][frame_num]
            ball_dict = tracks["ball"][frame_num]
            referee_dict = tracks["referees"][frame_num]

            # Draw Players
            for track_id, player in player_dict.items():
                color = player.get("team_color",(0,0,255))
                frame = self.draw_ellipse(frame, player["bbox"],color, track_id)

                if player.get('has_ball',False):
                    frame = self.draw_traingle(frame, player["bbox"],(0,0,255))

            # Draw Referee
            for _, referee in referee_dict.items():
                frame = self.draw_ellipse(frame, referee["bbox"],(0,255,255))
            
            # Draw ball 
            for track_id, ball in ball_dict.items():
                frame = self.draw_traingle(frame, ball["bbox"],(0,255,0))


            # Draw Team Ball Control
            frame = self.draw_team_ball_control(frame, frame_num, team_ball_control)

            output_video_frames.append(frame)

        return output_video_frames
