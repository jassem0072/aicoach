$createVideoScript = @"
import cv2
import numpy as np
import os

output_dir = r'C:\Users\USER\AiCoach\football_analysis-main\input_videos'
os.makedirs(output_dir, exist_ok=True)
output_path = os.path.join(output_dir, 'test_video.avi')

fourcc = cv2.VideoWriter_fourcc(*'XVID')
out = cv2.VideoWriter(output_path, fourcc, 24, (640, 480))

for i in range(72):
    frame = np.zeros((480, 640, 3), dtype=np.uint8)
    frame[:] = (34, 139, 34)

    out.write(frame)

out.release()
print(f'Created test video: {output_path}')
"@
