import numpy as np 
import cv2

class ViewTransformer():
    def __init__(self, frame_width=None, frame_height=None):
        court_width = 68
        court_length = 23.32

        ref_width, ref_height = 1920, 1080
        sx = (frame_width / ref_width) if frame_width else 1.0
        sy = (frame_height / ref_height) if frame_height else 1.0

        self.pixel_vertices = np.array([[110 * sx, 1035 * sy],
                               [265 * sx, 275 * sy],
                               [910 * sx, 260 * sy],
                               [1640 * sx, 915 * sy]])
        
        self.target_vertices = np.array([
            [0,court_width],
            [0, 0],
            [court_length, 0],
            [court_length, court_width]
        ])

        self.pixel_vertices = self.pixel_vertices.astype(np.float32)
        self.target_vertices = self.target_vertices.astype(np.float32)

        self.persepctive_trasnformer = cv2.getPerspectiveTransform(self.pixel_vertices, self.target_vertices)
        
        # Fallback linear scaling parameters (used when point is outside polygon)
        self.frame_width = frame_width
        self.frame_height = frame_height
        self.court_length = court_length
        self.court_width = court_width

    def _linear_scale(self, point):
        """Simple linear fallback: map pixel coordinates to pitch coordinates."""
        x = float(point[0])
        y = float(point[1])
        px = max(0, min(self.frame_width or x, x))
        py = max(0, min(self.frame_height or y, y))
        return [
            (px / max(1, self.frame_width or px)) * self.court_length,
            (py / max(1, self.frame_height or py)) * self.court_width,
        ]

    def transform_point(self,point):
        p = (int(point[0]),int(point[1]))
        is_inside = cv2.pointPolygonTest(self.pixel_vertices,p,False) >= 0
        if not is_inside:
            return np.array(self._linear_scale(point), dtype=np.float32)

        reshaped_point = point.reshape(-1,1,2).astype(np.float32)
        tranform_point = cv2.perspectiveTransform(reshaped_point,self.persepctive_trasnformer)
        return tranform_point.reshape(-1,2)

    def add_transformed_position_to_tracks(self,tracks):
        for object, object_tracks in tracks.items():
            for frame_num, track in enumerate(object_tracks):
                for track_id, track_info in track.items():
                    position = track_info['position_adjusted']
                    position = np.array(position)
                    position_trasnformed = self.transform_point(position)
                    if position_trasnformed is not None:
                        position_trasnformed = position_trasnformed.squeeze().tolist()
                    tracks[object][frame_num][track_id]['position_transformed'] = position_trasnformed