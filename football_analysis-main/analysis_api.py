"""Football Analysis API - FastAPI wrapper around the new pipeline modules.

Preserves the exact endpoint signatures and job-status responses of the legacy
app so the NestJS backend keeps working, but delegates all processing to the new
config / video_reader / detector / tracker / pipeline modules.
"""

import os
import sys
import time
import uuid
import queue
import threading
import traceback
from pathlib import Path
from typing import Optional

import base64
import cv2
import numpy as np
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel

# Add the football_analysis-main root to sys.path so all modules resolve
BASE_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE_DIR))

from config import AnalysisConfig, seed_everything
seed_everything()
from pipeline import AnalysisPipeline, save_web_mp4

# ---------------------------------------------------------------------------
# App setup
# ---------------------------------------------------------------------------

app = FastAPI(title="Football Analysis API", version="2.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# In-memory job store {job_id: JobDict}
jobs: dict = {}

# Single-worker job queue: serializes GPU usage across requests.
job_queue: "queue.Queue" = queue.Queue()

OUTPUT_DIR = BASE_DIR / "output"
OUTPUT_DIR.mkdir(exist_ok=True)

MODELS_DIR = BASE_DIR / "models"
STUBS_DIR = BASE_DIR / "stubs"

DEFAULT_MAX_ANALYSIS_FRAMES = None
MAX_ANALYSIS_FRAMES = int(os.getenv("ANALYSIS_MAX_FRAMES", str(DEFAULT_MAX_ANALYSIS_FRAMES if DEFAULT_MAX_ANALYSIS_FRAMES is not None else -1)))
if MAX_ANALYSIS_FRAMES == -1:
    MAX_ANALYSIS_FRAMES = None

# Model selection priority (smaller/faster first, to keep stride=1 feasible):
#   1. Explicit override via ANALYSIS_MODEL_PATH
#   2. Custom-trained model at models/best.pt
#   3. yolov8s.pt (fast, lightweight, still strong enough for pitch-wide players)
#   4. yolov8x.pt by name (auto-downloaded if needed)
    MODEL_OVERRIDE = os.getenv("ANALYSIS_MODEL_PATH")
    if MODEL_OVERRIDE:
        MODEL_PATH = MODEL_OVERRIDE
        print(f"[OK] Using model override from ANALYSIS_MODEL_PATH: {MODEL_PATH}")
    else:
        custom_model = MODELS_DIR / "best.pt"
        bundled_s = BASE_DIR / "yolov8s.pt"
        bundled_x = BASE_DIR / "yolov8x.pt"
        if custom_model.exists():
            MODEL_PATH = custom_model
            print(f"[OK] Using custom trained model: {MODEL_PATH}")
        elif bundled_s.exists():
            MODEL_PATH = bundled_s
            print(f"[OK] Using bundled yolov8s.pt: {MODEL_PATH}")
        elif bundled_x.exists():
            MODEL_PATH = bundled_x
            print(f"[OK] Using bundled yolov8x.pt: {MODEL_PATH}")
        else:
            MODEL_PATH = "yolov8s.pt"
            print("[WARN] No local model found; will auto-download yolov8s.pt")


# ---------------------------------------------------------------------------
# Request / Response models
# ---------------------------------------------------------------------------

class AnalyzeRequest(BaseModel):
    video_path: str
    video_id: Optional[int] = None
    use_stubs: bool = False


class JobStatus(BaseModel):
    job_id: str
    status: str
    progress: int
    message: str
    result: Optional[dict] = None


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def _cuda_available() -> bool:
    try:
        import torch
        return torch.cuda.is_available()
    except Exception:
        return False


def _update_job(job_id: str, **kwargs):
    job = jobs.get(job_id)
    if job:
        job.update(**kwargs)


def _progress_callback(job_id: str, stage: str, progress: int, message: str):
    _update_job(job_id, progress=progress, message=message)


def _analysis_worker():
    """Drain job_queue and run one analysis at a time on the GPU."""
    while True:
        item = job_queue.get()
        if item is None:
            job_queue.task_done()
            break
        job_id, video_path, use_stubs = item
        try:
            run_analysis(job_id, video_path, use_stubs)
        except Exception as exc:  # noqa: BLE001 - never let the worker die
            _update_job(job_id, status="failed", message=f"Worker error: {exc}")
            traceback.print_exc()
        finally:
            job_queue.task_done()


worker_thread = threading.Thread(target=_analysis_worker, daemon=True)
worker_thread.start()


# ---------------------------------------------------------------------------
# Analysis pipeline wrapper (runs in background thread)
# ---------------------------------------------------------------------------

def run_analysis(job_id: str, video_path: str, use_stubs: bool = False):
    """Run the full football analysis pipeline on a video."""
    job = jobs[job_id]

    try:
        config = AnalysisConfig(model_path=str(MODEL_PATH))
        pipeline = AnalysisPipeline(config)
        result = pipeline.run(
            video_path,
            job_id,
            progress_callback=lambda stage, progress, message: _progress_callback(job_id, stage, progress, message),
        )
        job.update(status="completed", progress=100, message="Analysis complete!", result=result)
        print(f"[{job_id}] Analysis complete!")
    except Exception as e:
        error_msg = f"Analysis failed: {str(e)}"
        print(f"[{job_id}] {error_msg}")
        traceback.print_exc()
        job.update(status="failed", progress=0, message=error_msg)


def render_team_heatmap(density, w_bins, h_bins, out_path):
    """Render a per-team position-density grid into a JPEG saved at out_path."""
    smooth = cv2.GaussianBlur(density, (0, 0), sigmaX=2.0, sigmaY=2.0)
    mx = smooth.max()
    norm = np.clip(smooth / mx, 0, 1) if mx > 0 else smooth
    heat = cv2.applyColorMap((norm * 255).astype(np.uint8), cv2.COLORMAP_HOT)

    disp_w, disp_h = w_bins * 8, h_bins * 8
    heat_up = cv2.resize(heat, (disp_w, disp_h), interpolation=cv2.INTER_LINEAR)

    pitch = np.zeros((disp_h, disp_w, 3), dtype=np.uint8)
    pitch[:] = (24, 90, 24)
    cv2.rectangle(pitch, (4, 4), (disp_w - 5, disp_h - 5), (220, 220, 220), 2)
    cv2.line(pitch, (disp_w // 2, 4), (disp_w // 2, disp_h - 5), (220, 220, 220), 2)
    cv2.circle(pitch, (disp_w // 2, disp_h // 2), max(8, disp_h // 10), (220, 220, 220), 2)

    blended = cv2.addWeighted(pitch, 0.5, heat_up, 0.65, 0)
    cv2.imwrite(out_path, blended)
    _, buf = cv2.imencode(".jpg", blended, [int(cv2.IMWRITE_JPEG_QUALITY), 85])
    return base64.b64encode(buf).decode("utf-8")


# ---------------------------------------------------------------------------
# API Endpoints
# ---------------------------------------------------------------------------

@app.get("/health")
def health():
    """Health check."""
    return {
        "status": "ok",
        "model": str(MODEL_PATH),
        "model_exists": Path(str(MODEL_PATH)).exists() if ("/" in str(MODEL_PATH) or "\\" in str(MODEL_PATH)) else True,
        "cuda": _cuda_available(),
    }


@app.post("/analyze")
def start_analysis(req: AnalyzeRequest):
    """Start a video analysis job (runs asynchronously)."""
    if not os.path.exists(req.video_path):
        raise HTTPException(status_code=404, detail=f"Video file not found: {req.video_path}")

    job_id = str(uuid.uuid4())[:8]
    jobs[job_id] = {
        "status": "queued",
        "progress": 0,
        "message": "Queued for analysis...",
        "result": None,
        "video_path": req.video_path,
        "video_id": req.video_id,
        "created_at": time.time(),
    }

    class JobDict(dict):
        def update(self, **kwargs):
            for k, v in kwargs.items():
                self[k] = v

    jobs[job_id] = JobDict(jobs[job_id])

    job_queue.put((job_id, req.video_path, req.use_stubs))

    return {"job_id": job_id, "status": "queued", "message": "Analysis queued"}


@app.get("/status/{job_id}")
def get_status(job_id: str):
    """Get the status of an analysis job."""
    if job_id not in jobs:
        raise HTTPException(status_code=404, detail=f"Job not found: {job_id}")

    job = jobs[job_id]
    return {
        "job_id": job_id,
        "status": job["status"],
        "progress": job["progress"],
        "message": job["message"],
        "result": job.get("result"),
    }


@app.get("/output/{filename}")
def get_output_video(filename: str):
    """Serve an analyzed output video file."""
    file_path = OUTPUT_DIR / filename
    if not file_path.exists():
        raise HTTPException(status_code=404, detail=f"Output file not found: {filename}")

    media_type = "video/mp4" if filename.endswith(".mp4") else "video/x-msvideo"
    return FileResponse(str(file_path), media_type=media_type)


@app.get("/jobs")
def list_jobs():
    """List all analysis jobs."""
    return [
        {
            "job_id": jid,
            "status": j["status"],
            "progress": j["progress"],
            "message": j["message"],
            "video_id": j.get("video_id"),
        }
        for jid, j in jobs.items()
    ]


# ---------------------------------------------------------------------------
# Run server
# ---------------------------------------------------------------------------

if __name__ == "__main__":
    import uvicorn

    print("Football Analysis API starting...")
    print(f"Base directory: {BASE_DIR}")
    print(f"Model: {MODEL_PATH}")
    print(f"Output directory: {OUTPUT_DIR}")
    uvicorn.run(app, host="0.0.0.0", port=8000)
