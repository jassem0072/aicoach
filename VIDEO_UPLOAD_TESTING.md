# Video Upload - Testing & Troubleshooting Guide

## Quick Test Steps

### 1. Start Backend
```bash
cd backend
npm run start:dev
```

Wait for: `🚀 Pitch Sense API running on http://localhost:3000`

### 2. Start Frontend
```bash
cd flutter_front
flutter run -d chrome
```

Wait for app to open in Chrome browser.

### 3. Test Upload
1. **Login** to the app (use any email/password or create new account)
2. **Navigate** to Coach tab (4th icon in bottom nav)
3. **Click** "UPLOAD MATCH VIDEO" button
4. **Select** a video file:
   - Recommended: Small MP4 file (under 50MB for testing)
   - Formats: MP4, AVI, MOV, WMV, FLV, WEBM
5. **Enter** title and description
6. **Click** "UPLOAD"
7. **Watch** for success message or check console for errors

## Common Errors & Solutions

### Error: "400 Bad Request"

**Possible Causes:**
1. Backend not running
2. Invalid JWT token
3. Missing required fields (title)
4. Wrong file format
5. File too large

**Solutions:**
```bash
# Restart backend
cd backend
npm run start:dev

# Check backend console for exact error
# Look for error messages in terminal
```

### Error: "path is unavailable on web"

**Status:** ✅ FIXED
- Updated code to use `file.bytes` instead of `file.path`
- Added `withData: true` to file picker

### Error: "No file uploaded"

**Solutions:**
1. Make sure you selected a video file
2. Check file size (max 500MB)
3. Check file format is supported
4. Look at browser console (F12) for errors

### Error: "Title is required"

**Solution:**
- Make sure you entered a title in the upload dialog
- Title field cannot be empty

### Error: "CORS"

**Status:** ✅ FIXED
- Backend has `origin: true` to allow all localhost
- Check `backend/src/main.ts` for CORS config

## Debug Console Output

### Backend Console (what to look for):
```
🚀 Pitch Sense API running on http://localhost:3000
📹 Video upload endpoint: http://localhost:3000/videos/upload
[POST] /videos/upload - processing...
```

### Browser Console (F12 → Console tab):
```
Uploading video: test.mp4 (12345678 bytes)
Content-Type: video/mp4
Title: Test Match
Upload response status: 201
Upload response body: {message: "Video uploaded successfully", ...}
```

## Test with Small File First

**Create a test video:**
1. Use your phone to record a 10-second video
2. Transfer to computer
3. Keep it under 50MB for first test
4. Use MP4 format (most compatible)

## Verify Backend Endpoints

Run the test script:
```powershell
.\test-video-upload.ps1
```

This will:
- Login/register a test user
- Get JWT token
- Check videos endpoint
- Display token for manual testing

## Manual Test with curl

If you want to test backend directly:

```bash
# 1. Login first
curl -X POST http://localhost:3000/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"password123"}'

# 2. Save the token from response

# 3. Upload video
curl -X POST http://localhost:3000/videos/upload \
  -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  -F "video=@path/to/video.mp4" \
  -F "title=Test Video" \
  -F "description=Test Description"
```

## Check Uploaded Files

Videos are stored in:
```
backend/uploads/videos/
```

Check if files are being created there.

## Database Check

Videos metadata is stored in SQLite:
```
backend/pitch_sense.db
```

You can use a SQLite browser to view the `videos` table.

## Network Tab Debug

1. Open Chrome DevTools (F12)
2. Go to Network tab
3. Click "UPLOAD MATCH VIDEO"
4. Select a file
5. Fill form and upload
6. Look for POST request to `/videos/upload`
7. Check:
   - Request Headers (Authorization token present?)
   - Request Payload (file and fields present?)
   - Response Status (200/201 = success, 400/500 = error)
   - Response Body (error message if failed)

## Success Indicators

✅ Upload successful when you see:
- Green snackbar message: "Video uploaded successfully!"
- Video appears in the list below upload button
- Backend console shows: Upload processed
- File created in `backend/uploads/videos/`
- Entry added to database

## File Size Limits

- **Max size**: 500MB
- **Recommended for testing**: 10-50MB
- **Browser may crash**: If file > 200MB on web

## Supported Video Formats

✅ Supported:
- MP4 (recommended)
- AVI
- MOV
- WMV
- FLV
- WEBM

❌ Not supported:
- MKV
- MPG
- 3GP
- Other formats

## Still Having Issues?

1. **Check both consoles**:
   - Backend terminal
   - Browser DevTools (F12)

2. **Restart everything**:
   ```bash
   # Kill backend
   Ctrl+C in backend terminal
   
   # Kill flutter
   Ctrl+C in flutter terminal
   
   # Restart backend
   cd backend
   npm run start:dev
   
   # Restart frontend
   cd flutter_front
   flutter run -d chrome
   ```

3. **Clear browser cache**:
   - Press F12
   - Right-click refresh button
   - Choose "Empty Cache and Hard Reload"

4. **Check backend logs**:
   - Look for error messages
   - Look for stack traces
   - Copy error and search online

5. **Verify JWT token**:
   - Open browser console
   - Type: `localStorage` and press Enter
   - Look for `auth_token`
   - Should be a long string starting with "eyJ"

## Development Tips

- Start with small files (under 20MB)
- Use MP4 format
- Test on localhost first
- Check console logs frequently
- Keep DevTools open while testing
- Monitor backend terminal for errors

## Need Help?

Check the error message carefully:
- "No file uploaded" → File not attached properly
- "Title is required" → Form validation failed
- "Only video files allowed" → Wrong file format
- "400 Bad Request" → Check backend console for details
- "401 Unauthorized" → Token expired, try logging in again
- "413 Payload Too Large" → File exceeds size limit
