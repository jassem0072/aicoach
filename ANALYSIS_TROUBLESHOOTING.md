# Football Analysis - Troubleshooting Guide

## Quick Diagnosis Scripts

Run these scripts to identify the problem:

```powershell
# 1. Check if Python service is running
.\test-python-analysis.ps1

# 2. Debug stuck analysis at 10%
.\debug-stuck-analysis.ps1

# 3. Full end-to-end test
.\test-analysis-full.ps1
```

## Common Issues

### 1. Analysis Stuck at 10% (Detecting Players YOLO)

**Symptoms:**
- Progress bar shows "Detecting players (YOLO)... 10%"
- Never progresses beyond this stage
- Python console may show errors or be frozen

**Root Causes:**

#### A. Python Service Crashed
**Check:** Look at Python console for error messages
**Solution:**
```powershell
# Restart Python service
# In Python terminal: Ctrl+C
cd football_analysis-main
python analysis_api.py
```

#### B. Video File Too Large
**Check:** Video size in `backend/uploads/videos/`
**Solution:**
- Test with a short clip (5-10 seconds)
- Large videos (>100MB) can take 10+ minutes
- Consider using a smaller resolution

#### C. YOLO Model Not Loading
**Check:** Look for YOLO download messages in Python console
**Solution:**
```powershell
# Check models directory
cd football_analysis-main\models
dir

# If no best.pt, it will download yolov8x.pt (136MB)
# Wait for download to complete
```

#### D. Insufficient Resources
**Check:** Task Manager - CPU/RAM usage
**Solution:**
- Close other applications
- Try with GPU if available (requires CUDA)
- Use shorter videos for testing

### 2. 401 Unauthorized on Login

**Symptoms:**
```
POST http://localhost:3000/auth/login 401 (Unauthorized)
```

**Solutions:**

#### A. Wrong Credentials
```powershell
# Try these default credentials:
Email: coach@test.com
Password: test123

# Or register a new account in the app
```

#### B. Stale Token
```javascript
// Clear browser storage
localStorage.clear()
// Then refresh page and login again
```

#### C. Backend Not Running
```powershell
# Check if backend is running
curl http://localhost:3000

# If not, start it:
cd backend
npm run start:dev
```

### 3. JSON Parse Error (Stats Endpoint)

**Symptoms:**
```
Error fetching stats: FormatException: Unexpected end of JSON input
```

**Root Cause:** Stats endpoint returning empty/invalid response

**Solutions:**

#### A. Database Empty
```powershell
# Backend needs sample data
# Login first, then check if stats exist
curl http://localhost:3000/stats/latest -H "Authorization: Bearer YOUR_TOKEN"
```

#### B. Backend Error
```powershell
# Check backend console for errors
# Look for database connection issues
```

#### C. CORS Issue
```javascript
# Check browser console (F12) for CORS errors
# Backend should have: app.enableCors({ origin: true })
```

### 4. Video Upload Fails

**Symptoms:**
- Upload button doesn't work
- Error: "Failed to read file"
- 400 Bad Request

**Solutions:**

#### A. File Too Large
- Max size: 500MB
- Browser may crash with files >200MB
- Test with smaller files first

#### B. Wrong Format
- Supported: MP4, AVI, MOV, WMV, FLV, WEBM
- Not supported: MKV, MPG, 3GP
- Convert to MP4 if unsure

#### C. Authentication Expired
- Logout and login again
- Check localStorage has auth_token

## Step-by-Step Troubleshooting

### Step 1: Verify All Services Running

```powershell
# 1. Python API (port 8000)
curl http://localhost:8000/health

# Should return: {"status":"ok","model":"yolov8x.pt"}

# 2. NestJS Backend (port 3000)
curl http://localhost:3000

# Should return 404 (normal - means it's running)

# 3. Flutter App
# Should be visible in Chrome browser
```

### Step 2: Check Python Console

Look for these messages:
```
✓ GOOD:
INFO:     Started server process
INFO:     Uvicorn running on http://0.0.0.0:8000
Loaded YOLO model: yolov8x

✗ BAD:
ModuleNotFoundError: No module named 'ultralytics'
FileNotFoundError: models/best.pt
CUDA error: out of memory
```

### Step 3: Check Backend Console

Look for these messages:
```
✓ GOOD:
🚀 Pitch Sense API running on http://localhost:3000
📹 Video upload endpoint: http://localhost:3000/videos/upload

✗ BAD:
Error: Cannot find module
TypeError: Cannot read property
Port 3000 is already in use
```

### Step 4: Test with Small Video

```powershell
# Use a 5-10 second clip for testing
# Convert long videos:
# ffmpeg -i input.mp4 -ss 00:00:00 -t 00:00:10 -c copy output.mp4
```

### Step 5: Monitor Analysis Progress

```powershell
# Run debug script while analysis is running
.\debug-stuck-analysis.ps1

# Watch Python console for processing messages
# Should see: "Processing frame 1/300..."
```

## Python Service Issues

### Issue: Module Not Found

```
ModuleNotFoundError: No module named 'ultralytics'
```

**Solution:**
```powershell
cd football_analysis-main
pip install -r requirements.txt

# Or manually:
pip install ultralytics opencv-python supervision scikit-learn pandas numpy fastapi uvicorn
```

### Issue: YOLO Model Not Found

```
FileNotFoundError: models/best.pt
```

**Solution:**
- The custom `best.pt` model is not included
- System will auto-download `yolov8x.pt` (136MB)
- Wait for download to complete (check Python console)

### Issue: Python Crash During Analysis

**Check Python console for:**
- Out of memory errors
- OpenCV errors
- YOLO errors

**Solutions:**
- Reduce video resolution
- Use shorter clips
- Restart Python service
- Check Task Manager for memory usage

## Backend Issues

### Issue: Database Not Updating

**Check:**
```powershell
# Look in backend/pitch_sense.db
# Videos table should have entries
```

**Solution:**
```powershell
# Delete database and restart backend
rm backend/pitch_sense.db
cd backend
npm run start:dev
```

### Issue: Video Files Not Found

**Check:**
```powershell
# Videos should be in:
dir backend/uploads/videos/

# Analyzed videos in:
dir backend/uploads/analyzed/
```

## Performance Optimization

### For Faster Analysis:

1. **Use Shorter Videos**
   - 10-30 seconds for testing
   - Full match analysis can take 1-2 hours

2. **Lower Resolution**
   - 720p instead of 1080p
   - Use ffmpeg to resize:
     ```
     ffmpeg -i input.mp4 -vf scale=1280:720 output.mp4
     ```

3. **Use GPU (if available)**
   - Requires CUDA toolkit
   - 10-20x faster than CPU
   - Check: `nvidia-smi`

4. **Reduce FPS**
   - Process every 2nd or 3rd frame
   - Modify analysis_api.py

## Monitoring Commands

### Check Services
```powershell
# Python service
curl http://localhost:8000/health

# Backend
curl http://localhost:3000/videos

# Check active analysis jobs
curl http://localhost:8000/jobs
```

### Check Logs
```powershell
# Backend logs: In terminal running npm run start:dev
# Python logs: In terminal running python analysis_api.py
# Browser logs: F12 → Console tab
```

### Check Files
```powershell
# Uploaded videos
dir backend\uploads\videos

# Analyzed videos
dir backend\uploads\analyzed

# Database
# Use SQLite browser to view pitch_sense.db
```

## Still Having Issues?

1. **Collect Logs:**
   - Backend console output
   - Python console output  
   - Browser console (F12)

2. **Check File Sizes:**
   - Video file size
   - Available disk space
   - Available RAM

3. **Test with Sample Video:**
   - Use a 5-second 720p MP4
   - Should process in under 2 minutes on CPU

4. **Restart Everything:**
   ```powershell
   # Kill all terminals
   # Re-run:
   .\start-all.bat
   ```

5. **Check GitHub Issues:**
   - https://github.com/abdullahtarek/football_analysis/issues
   - Look for similar problems

## Quick Fixes

```powershell
# Fix 1: Reset everything
rm backend/pitch_sense.db
cd backend && npm run start:dev

# Fix 2: Clear browser storage
# F12 → Application → Clear Storage

# Fix 3: Reinstall Python packages
cd football_analysis-main
pip install --force-reinstall -r requirements.txt

# Fix 4: Use start script
.\start-all.bat
```

## Testing Checklist

Before reporting a bug, verify:

- [ ] Python service running (http://localhost:8000/health)
- [ ] Backend running (http://localhost:3000)
- [ ] Can login to Flutter app
- [ ] Can upload a video successfully
- [ ] Tested with a SHORT video (<10 seconds)
- [ ] Checked Python console for errors
- [ ] Checked backend console for errors
- [ ] Checked browser console (F12) for errors
- [ ] Tried with different video file
- [ ] Restarted all services

## Expected Timings

| Video Length | Resolution | Device | Expected Time |
|--------------|------------|--------|---------------|
| 10 seconds   | 720p       | CPU    | 1-2 minutes   |
| 30 seconds   | 720p       | CPU    | 3-5 minutes   |
| 1 minute     | 1080p      | CPU    | 10-15 minutes |
| 10 minutes   | 1080p      | CPU    | 1-2 hours     |
| 10 seconds   | 720p       | GPU    | 10-20 seconds |
| 1 minute     | 1080p      | GPU    | 2-3 minutes   |

**Note:** First run will be slower due to YOLO model download.
