# Quick Fix Guide - Backend Crashed

## Problem
Backend stopped responding after video upload.

**Error:** `Failed to load resource: net::ERR_CONNECTION_REFUSED`

## Quick Solution

### Step 1: Restart Backend
```powershell
.\restart-backend.bat
```

This will:
1. Kill any hung Node processes
2. Rebuild the backend
3. Restart the server

### Step 2: Refresh Flutter App
1. In Chrome, press `F5` to refresh
2. Login again
3. Video should be uploaded successfully

## Why Did It Crash?

The 70MB video upload likely caused:
1. **Memory overflow** - Large file in memory
2. **Timeout** - Processing took too long
3. **Body parser issue** - Default limits exceeded

## Fixes Applied

1. **Disabled default body parser** - Multer handles file uploads
2. **Increased error logging** - Better crash diagnosis
3. **Added restart script** - Quick recovery

## Prevention Tips

### For Large Videos:

1. **Compress before upload:**
   ```powershell
   # Use ffmpeg to reduce size:
   ffmpeg -i input.mp4 -vcodec h264 -crf 28 output.mp4
   ```

2. **Use shorter clips for testing:**
   ```powershell
   # Extract 10 seconds:
   ffmpeg -i input.mp4 -ss 00:00:00 -t 00:00:10 -c copy short.mp4
   ```

3. **Lower resolution:**
   ```powershell
   # Resize to 720p:
   ffmpeg -i input.mp4 -vf scale=1280:720 output_720p.mp4
   ```

## Manual Restart (if script fails)

### Kill Node:
```powershell
taskkill /F /IM node.exe
```

### Restart Backend:
```powershell
cd backend
npm run build
npm run start:dev
```

## Check If Services Are Running

```powershell
# Check backend
curl http://localhost:3000

# Check Python
curl http://localhost:8000/health
```

## Test Video Upload

After restarting, test with a small video first:

1. Use a 5-10 second clip
2. 720p resolution or lower
3. MP4 format
4. Ideally under 20MB

## If Still Crashing

1. **Check available RAM:**
   - Open Task Manager
   - Check memory usage
   - Close other applications

2. **Check disk space:**
   - Ensure enough space in `backend/uploads/`
   - Need 2x the video size free

3. **Check backend console:**
   - Look for error messages before crash
   - May show:
     - `FATAL ERROR: Reached heap limit`
     - `Error: Request entity too large`
     - `TimeoutError`

4. **Increase Node memory:**
   ```powershell
   # In backend folder:
   set NODE_OPTIONS=--max-old-space-size=4096
   npm run start:dev
   ```

## Video Already Uploaded?

Even though backend crashed, the video might be saved:

```powershell
# Check uploads folder:
dir backend\uploads\videos

# Check database:
# Use SQLite browser to view backend\pitch_sense.db
# Look in 'videos' table
```

If video is there, just restart backend and it will appear in the app!

## Monitoring Upload

To see upload progress in backend console, uploads will log:
```
[Nest] INFO Received video upload: filename.mp4
[Nest] INFO File size: 70474495 bytes
[Nest] INFO Saving to database...
[Nest] INFO Upload complete: ID 1
```

## Future Improvements

To prevent crashes:
1. Stream uploads instead of loading into memory
2. Add upload progress API
3. Implement chunked uploads
4. Add request timeout handling
5. Validate file size before processing

## Current Workaround

**Best practice for now:**
1. Keep videos under 50MB
2. Use compressed MP4 files
3. Test with short clips first
4. Monitor backend console during upload
5. Restart backend if it becomes unresponsive

## Success Indicators

Backend is healthy when you see:
```
🚀 Pitch Sense API running on http://localhost:3000
📹 Video upload endpoint: http://localhost:3000/videos/upload
⚙️  Analysis API proxy: Python service on port 8000
```

## Still Need Help?

1. Run: `.\debug-stuck-analysis.ps1`
2. Check: `ANALYSIS_TROUBLESHOOTING.md`
3. Collect logs from:
   - Backend console
   - Python console
   - Browser console (F12)
