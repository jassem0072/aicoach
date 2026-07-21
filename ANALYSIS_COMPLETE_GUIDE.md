# Football Analysis - Complete Integration Guide

## Overview

The AiCoach app now includes real AI-powered match analysis using YOLO computer vision. Coaches can upload match videos and get detailed analytics including:

- **Player Detection & Tracking** - YOLO + ByteTrack
- **Team Assignment** - KMeans clustering on jersey colors
- **Speed & Distance Estimation** - Real-world measurements
- **Ball Control Analysis** - Possession percentage per team
- **Annotated Video Output** - Overlays with player IDs, speeds, distances

## Architecture

```
Flutter Web → NestJS Backend → Python FastAPI → football_analysis pipeline
(Port Chrome)   (Port 3000)      (Port 8000)    (YOLO + OpenCV)
```

## Quick Start

### Option 1: Use Startup Script
```powershell
.\start-all.bat
```

This starts all 3 services automatically.

### Option 2: Manual Start (3 terminals)

**Terminal 1 - Python Analysis API:**
```powershell
cd football_analysis-main
python analysis_api.py
# Wait for: "Uvicorn running on http://0.0.0.0:8000"
```

**Terminal 2 - NestJS Backend:**
```powershell
cd backend
npm run start:dev
# Wait for: "🚀 Pitch Sense API running on http://localhost:3000"
```

**Terminal 3 - Flutter Web:**
```powershell
cd flutter_front
flutter run -d chrome
# Wait for browser to open
```

## Using the Analysis Feature

### Step 1: Login
- Email: `coach@test.com`
- Password: `test123`
- Or create a new account

### Step 2: Upload Video
1. Navigate to **Coach** tab (4th icon)
2. Click **"UPLOAD MATCH VIDEO"**
3. Select a football match video
   - **Recommended:** Start with a 5-10 second clip
   - **Formats:** MP4, AVI, MOV, WMV, FLV, WEBM
   - **Max size:** 500MB
4. Enter title and description
5. Click **UPLOAD**

### Step 3: Start Analysis
1. Click on the uploaded video card
2. Click **"ANALYZE MATCH"** button
3. Watch the progress dialog:
   - Reading video
   - Detecting players (YOLO)
   - Tracking objects (ByteTrack)
   - Assigning teams (KMeans)
   - Camera movement analysis
   - Ball tracking
   - Speed & distance calculation
   - Generating annotations
   - Saving results

Progress updates every 2 seconds.

### Step 4: View Results
Once complete, you'll see 3 tabs:

**1. Analyzed Video**
- Plays the annotated video
- Shows player markers with IDs
- Speed overlays (km/h)
- Distance traveled (meters)
- Ball control percentage at bottom

**2. Ball Control**
- Possession percentage per team
- Visual breakdown with team colors
- Total frames analyzed

**3. Player Stats**
- Table of all detected players
- Speed (km/h) for each player
- Distance covered (meters)
- Team assignment

## Test Scripts

### 1. Quick Python Check
```powershell
.\test-python-analysis.ps1
```
- Verifies Python service is running
- Checks YOLO models
- Lists uploaded videos

### 2. Debug Stuck Analysis
```powershell
.\debug-stuck-analysis.ps1
```
- Identifies why analysis is stuck
- Checks service status
- Shows active jobs
- Provides recommendations

### 3. Full End-to-End Test
```powershell
.\test-analysis-full.ps1
```
- Tests complete flow: Auth → Upload → Analyze → Results
- Polls for completion
- Displays final statistics

## File Locations

### Uploaded Videos
```
backend/uploads/videos/
```
Original uploaded match videos

### Analyzed Videos
```
backend/uploads/analyzed/
```
Processed videos with annotations

### YOLO Models
```
football_analysis-main/models/
```
- Custom: `best.pt` (not included)
- Default: `yolov8x.pt` (auto-downloads, 136MB)

### Database
```
backend/pitch_sense.db
```
SQLite database with all metadata

## API Endpoints

### Video Management
```
POST   /videos/upload              Upload video
GET    /videos                     List all videos
GET    /videos/:id                 Get video details
DELETE /videos/:id                 Delete video
GET    /videos/:id/stream          Stream original video
```

### Analysis
```
POST   /videos/:id/analyze         Trigger analysis
GET    /videos/:id/analysis-status Poll analysis progress
GET    /videos/:id/analyzed-stream Stream analyzed video
POST   /videos/:id/save-analysis   Save analysis data
```

### Python API
```
GET    /health                     Health check
POST   /analyze                    Start analysis job
GET    /status/:job_id             Get job status
GET    /output/:filename           Download output video
```

## Troubleshooting

### Analysis Stuck at 10%
**Most common issue.** See `ANALYSIS_TROUBLESHOOTING.md` for detailed fixes.

**Quick fixes:**
1. Check Python console for errors
2. Restart Python service (Ctrl+C, then `python analysis_api.py`)
3. Try with a shorter video (<10 seconds)
4. Check Task Manager for resource usage

### 401 Unauthorized
**Cause:** Invalid or expired token

**Fix:**
```javascript
// In browser console (F12):
localStorage.clear()
// Then refresh and login again
```

### JSON Parse Error
**Cause:** Empty response from stats endpoint

**Fix:**
- Check backend console for errors
- Verify backend is running
- Try logging out and back in

## Performance Tips

### For Faster Analysis:

1. **Use Shorter Videos**
   - 10-30 seconds for testing
   - Full matches take 1-2 hours

2. **Lower Resolution**
   ```powershell
   # Resize with ffmpeg:
   ffmpeg -i input.mp4 -vf scale=1280:720 output.mp4
   ```

3. **Use GPU** (if available)
   - Requires NVIDIA GPU + CUDA
   - 10-20x faster than CPU

4. **Extract Clips**
   ```powershell
   # Get first 10 seconds:
   ffmpeg -i input.mp4 -ss 00:00:00 -t 00:00:10 -c copy output.mp4
   ```

## Expected Processing Times

| Video Length | Resolution | Device | Time      |
|--------------|------------|--------|-----------|
| 10 seconds   | 720p       | CPU    | 1-2 min   |
| 30 seconds   | 720p       | CPU    | 3-5 min   |
| 1 minute     | 1080p      | CPU    | 10-15 min |
| 10 seconds   | 720p       | GPU    | 10-20 sec |

**Note:** First run downloads YOLO model (136MB).

## What Gets Analyzed

### Player Detection
- All players on the field
- Goalkeepers (if using best.pt model)
- Referees

### Team Assignment
- Automatic color-based clustering
- Assigns each player to Team 1 or Team 2
- Based on jersey color analysis

### Tracking
- Persistent IDs across frames
- Handles occlusions
- Tracks player movements

### Speed & Distance
- Real-world measurements (km/h, meters)
- Camera movement compensation
- Per-player statistics

### Ball Control
- Frame-by-frame possession
- Team 1 vs Team 2 percentage
- Based on proximity to ball

## Output Format

### Annotated Video
- MP4 format
- Same resolution as input
- Overlays:
  - Player bounding boxes
  - Player IDs
  - Speed indicators
  - Distance traveled
  - Ball position
  - Team colors
  - Ball control % at bottom

### JSON Stats
```json
{
  "ball_possession_team1": 45.2,
  "ball_possession_team2": 54.8,
  "player_stats": [
    {
      "player_id": 1,
      "team": 1,
      "speed_kmh": 18.5,
      "distance_m": 245.8
    }
  ],
  "team_colors": {
    "team1": [255, 0, 0],
    "team2": [0, 0, 255]
  }
}
```

## Known Limitations

1. **No Custom Model**
   - `best.pt` not included
   - Using `yolov8x.pt` instead
   - Goalkeeper detection less accurate

2. **Processing Time**
   - CPU analysis is slow
   - Large videos (>1min) take 15+ minutes
   - GPU recommended for production

3. **Browser Limitations**
   - Video upload >200MB may crash browser
   - Web video player has format limitations

4. **Analysis Accuracy**
   - Depends on video quality
   - Better with fixed camera angle
   - Struggles with heavy occlusion

## Future Enhancements

- [ ] Real-time progress streaming (websockets)
- [ ] GPU auto-detection
- [ ] Custom model training interface
- [ ] Heatmap visualization
- [ ] Pass network analysis
- [ ] Formation detection
- [ ] Event detection (goals, fouls, etc.)
- [ ] Multi-camera support
- [ ] Export to video editing software

## Documentation

- `VIDEO_UPLOAD_GUIDE.md` - Video upload feature
- `VIDEO_UPLOAD_TESTING.md` - Upload testing guide
- `ANALYSIS_TROUBLESHOOTING.md` - Troubleshooting guide (detailed)
- `IMPLEMENTATION_STATUS.md` - Complete feature status
- `test-analysis-full.ps1` - Full integration test script
- `test-python-analysis.ps1` - Python service test
- `debug-stuck-analysis.ps1` - Debug stuck analysis

## Support

**Issues?**
1. Run `.\debug-stuck-analysis.ps1`
2. Check `ANALYSIS_TROUBLESHOOTING.md`
3. Review console logs (Python, Backend, Browser)
4. Test with a 5-second 720p MP4 clip

**GitHub:**
- https://github.com/abdullahtarek/football_analysis

## Summary

✅ **What Works:**
- Video upload (web-compatible with bytes)
- Real AI analysis with YOLO + OpenCV
- Progress tracking with 11 stages
- Annotated video output
- Detailed statistics (ball control, player stats)
- Video playback in browser

⚠️ **Known Issues:**
- Analysis can get stuck at 10% (usually Python crash)
- Large videos are slow on CPU
- Auth token can expire during long analysis

🚀 **Best Practice:**
- Start with 5-10 second clips for testing
- Use 720p resolution
- Monitor Python console during analysis
- Keep all 3 services running
