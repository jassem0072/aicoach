# How to Restart Everything After Backend Crash

## Quick Restart (Recommended)

### Option 1: Use Restart Script
```powershell
.\restart-backend.bat
```

Then refresh your Flutter app in Chrome (F5).

### Option 2: Use Start-All Script
```powershell
# This will restart ALL services
.\start-all.bat
```

## Manual Restart

If scripts don't work, follow these steps:

### Step 1: Kill All Processes

```powershell
# Kill Node.js (backend)
taskkill /F /IM node.exe

# Kill Python (if needed)
taskkill /F /IM python.exe

# Close Chrome with Flutter app
```

### Step 2: Restart Services (3 terminals)

**Terminal 1 - Python Analysis API:**
```powershell
cd C:\Users\USER\AiCoach\football_analysis-main
python analysis_api.py
```
Wait for: `Uvicorn running on http://0.0.0.0:8000`

**Terminal 2 - NestJS Backend:**
```powershell
cd C:\Users\USER\AiCoach\backend
npm run start:dev
```
Wait for: `🚀 Pitch Sense API running on http://localhost:3000`

**Terminal 3 - Flutter Web:**
```powershell
cd C:\Users\USER\AiCoach\flutter_front
flutter run -d chrome
```
Wait for browser to open.

### Step 3: Test Services

```powershell
# Test Python
curl http://localhost:8000/health

# Test Backend
curl http://localhost:3000/videos

# Flutter should be visible in Chrome
```

## After Restart

1. **Login again** to the Flutter app
2. **Check if video was uploaded:**
   - Go to Coach tab
   - Your video might already be there!
3. **If video is missing:**
   - Upload again (use a smaller file if possible)

## Check Uploaded Videos

```powershell
# Check filesystem
dir C:\Users\USER\AiCoach\backend\uploads\videos

# Check database
# Open backend\pitch_sense.db in SQLite browser
# Look in 'videos' table
```

## Verify Everything Works

Run the test script:
```powershell
.\test-python-analysis.ps1
```

Should show:
```
✓ Python API is running
✓ Backend is running  
✓ Found X uploaded video(s)
```

## Common Issues After Restart

### Issue: Port Already in Use

**Error:** `Port 3000 is already in use`

**Fix:**
```powershell
# Find and kill the process:
netstat -ano | findstr :3000

# Kill it (replace PID with actual process ID):
taskkill /F /PID <PID>
```

### Issue: Python Won't Start

**Error:** `ModuleNotFoundError` or `ImportError`

**Fix:**
```powershell
cd football_analysis-main
pip install -r requirements.txt
```

### Issue: Flutter Won't Compile

**Error:** Compilation errors

**Fix:**
```powershell
cd flutter_front
flutter clean
flutter pub get
flutter run -d chrome
```

### Issue: Database Locked

**Error:** `database is locked`

**Fix:**
```powershell
# Close all database connections
# Restart backend
cd backend
npm run start:dev
```

## Reset Everything (Nuclear Option)

If nothing works, completely reset:

```powershell
# 1. Kill all processes
taskkill /F /IM node.exe
taskkill /F /IM python.exe

# 2. Delete database (will lose data!)
del C:\Users\USER\AiCoach\backend\pitch_sense.db

# 3. Clean Flutter
cd flutter_front
flutter clean

# 4. Rebuild backend
cd ..\backend
npm run build

# 5. Start everything fresh
cd ..
.\start-all.bat
```

## Prevention

To avoid crashes:

1. **Use smaller videos:**
   - Under 50MB recommended
   - 5-10 seconds for testing
   - 720p resolution

2. **Compress videos before upload:**
   ```powershell
   ffmpeg -i large.mp4 -vcodec h264 -crf 28 compressed.mp4
   ```

3. **Monitor backend console:**
   - Watch for error messages
   - Look for memory warnings

4. **Close other apps:**
   - Free up RAM
   - Reduce CPU load

## Health Check After Restart

Run this to verify all services:

```powershell
# 1. Python
curl http://localhost:8000/health
# Should return: {"status":"ok","model":"yolov8x.pt"}

# 2. Backend
curl http://localhost:3000
# Should return 404 (that's OK - means it's running)

# 3. Check uploads folder
dir backend\uploads\videos
# Should show your uploaded videos

# 4. Flutter app
# Should be visible in Chrome
# Should be able to login
```

## When to Restart Each Service

### Restart Python API when:
- Analysis gets stuck at 10%
- Python console shows errors
- After modifying analysis_api.py

### Restart Backend when:
- Upload fails or hangs
- 401 Unauthorized errors
- After modifying backend code
- Backend console shows errors

### Restart Flutter when:
- UI is broken or not updating
- After modifying Flutter code
- After clearing browser storage

## Quick Commands Reference

```powershell
# Kill specific process
taskkill /F /IM node.exe
taskkill /F /IM python.exe

# Start Python
cd football_analysis-main && python analysis_api.py

# Start Backend
cd backend && npm run start:dev

# Start Flutter
cd flutter_front && flutter run -d chrome

# Check ports
netstat -ano | findstr :3000
netstat -ano | findstr :8000

# Test services
curl http://localhost:8000/health
curl http://localhost:3000
```

## Still Having Issues?

1. Read `QUICK_FIX.md`
2. Read `ANALYSIS_TROUBLESHOOTING.md`
3. Run `.\debug-stuck-analysis.ps1`
4. Check all console logs
5. Try with a very small test video (5 seconds)

## Success Indicators

You know everything is working when:

✅ Python console shows: `Uvicorn running on http://0.0.0.0:8000`
✅ Backend console shows: `🚀 Pitch Sense API running on http://localhost:3000`
✅ Flutter app opens in Chrome
✅ Can login successfully
✅ Can see uploaded videos in Coach tab
✅ Can click ANALYZE MATCH without errors

## Summary

**Most common fix:**
```powershell
.\restart-backend.bat
```

Then refresh Flutter app (F5) and login again.

That's it! Your video is probably already uploaded and saved.
