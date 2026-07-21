import cv2


def read_video(video_path, max_frames=None, sample_every=1):
    """Read frames with optional striding to keep memory bounded.

    Returns (frames, sample_stride, fps, width, height).
    """
    cap = cv2.VideoCapture(video_path)
    total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
    fps = float(cap.get(cv2.CAP_PROP_FPS) or 24.0)
    width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
    height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)

    sample_stride = max(1, int(sample_every))

    frames = []
    frame_idx = 0
    while True:
        ret, frame = cap.read()
        if not ret:
            break

        if frame_idx % sample_stride == 0:
            frames.append(frame)
            if max_frames is not None and max_frames > 0 and len(frames) >= max_frames:
                break

        frame_idx += 1

    cap.release()
    return frames, sample_stride, fps, width, height


def save_video(ouput_video_frames, output_video_path, fps=24):
    if not ouput_video_frames:
        return False
    fourcc = cv2.VideoWriter_fourcc(*'XVID')
    h, w = ouput_video_frames[0].shape[:2]
    out = cv2.VideoWriter(output_video_path, fourcc, fps, (w, h))
    for frame in ouput_video_frames:
        out.write(frame)
    out.release()
    return True