# 🔧 Troubleshooting Guide

## Issue: App Stuck on Loading Screen

If you see the red spinning circle with "PITCH SENSE" text and it never loads, here's how to fix it:

---

## ✅ Solution Steps

### Step 1: Open Browser Developer Tools

1. **Open http://localhost:8080** in Chrome
2. Press **F12** to open Developer Tools
3. Click on the **Console** tab
4. Look for any error messages (they'll be in red)

### Step 2: Check for Common Errors

#### Error: "Failed to load main.dart.js"
**Solution:** Clear browser cache
```
Chrome: Ctrl + Shift + Delete
Select "Cached images and files"
Click "Clear data"
Reload: Ctrl + Shift + R
```

#### Error: "ServiceWorker" related
**Solution:** Disable service worker caching
1. In Chrome DevTools, go to **Application** tab
2. Click **Service Workers** on the left
3. Click **Unregister** for localhost:8080
4. Reload the page

#### Error: "flutter.js not found"
**Solution:** Rebuild the Docker container
```bash
docker-compose down
docker-compose build --no-cache
docker-compose up -d
```

---

## 🔍 Quick Diagnostics

### Check 1: Verify Container is Running
```bash
docker ps
```
**Expected:** You should see `pitch_sense_app` with status "Up"

### Check 2: Check Container Logs
```bash
docker-compose logs
```
**Look for:** Any error messages

### Check 3: Test Nginx is Serving Files
Open in browser:
- http://localhost:8080/flutter.js (should download a file)
- http://localhost:8080/manifest.json (should show JSON)

---

## 🚀 Complete Reset (Nuclear Option)

If nothing else works, do a complete reset:

```bash
# Stop and remove everything
docker-compose down
docker rmi flutter_front-flutter_web

# Clear Docker build cache
docker builder prune -af

# Rebuild from scratch
docker-compose build --no-cache
docker-compose up -d

# Clear browser cache
# Chrome: Ctrl + Shift + Delete

# Open in incognito mode
# Chrome: Ctrl + Shift + N
# Then go to: http://localhost:8080
```

---

## 🐛 Common Issues & Solutions

### Issue 1: "Cannot connect to localhost:8080"
**Cause:** Container not running
**Solution:**
```bash
docker ps  # Check if container is running
docker-compose up -d  # Start it
```

### Issue 2: White screen (no loading animation)
**Cause:** index.html not loading
**Solution:**
```bash
# Check nginx logs
docker-compose logs pitch_sense_app

# Verify files are in container
docker exec pitch_sense_app ls -la /usr/share/nginx/html/
```

### Issue 3: Stuck on loading screen
**Cause:** JavaScript errors
**Solution:**
1. Open browser console (F12)
2. Look for errors
3. If you see "FlutterLoader" errors, the Flutter app isn't initializing

---

## 📋 Checklist Before Asking for Help

- [ ] Checked browser console (F12) for errors
- [ ] Cleared browser cache (Ctrl + Shift + Delete)
- [ ] Tried in incognito mode (Ctrl + Shift + N)
- [ ] Verified container is running (`docker ps`)
- [ ] Checked container logs (`docker-compose logs`)
- [ ] Tried complete reset (see above)
- [ ] Tested in different browser (Firefox, Edge)

---

## 🔧 Advanced Debugging

### Check Build Output
```bash
# Exec into container
docker exec -it pitch_sense_app sh

# Check what files exist
ls -la /usr/share/nginx/html/
cat /usr/share/nginx/html/index.html

# Exit
exit
```

### Check Network Tab
1. Open Chrome DevTools (F12)
2. Go to **Network** tab
3. Reload page (Ctrl + R)
4. Look for:
   - ✅ index.html (200 OK)
   - ✅ flutter.js (200 OK)
   - ✅ main.dart.js (200 OK)
   - ❌ Any 404 errors

### Manual Test Flutter Build
```bash
# If you have Flutter installed locally
flutter build web --release

# Then copy to a local server and test
# This helps isolate if it's a Docker issue or Flutter issue
```

---

## 💬 Get Browser Console Output

To share errors for troubleshooting:

1. Open http://localhost:8080
2. Press **F12**
3. Click **Console** tab
4. Right-click in console
5. Select "Save as..."
6. Save the console output to a file

---

## 🎯 Expected Working State

When everything is working correctly, you should see:

1. **Container Status:**
   ```bash
   $ docker ps
   # Should show: pitch_sense_app   Up X seconds   0.0.0.0:8080->80/tcp
   ```

2. **Browser Console:**
   - No red errors
   - "Flutter initialized" message (or similar)
   - Application loads within 3-5 seconds

3. **Visual:**
   - Loading screen appears briefly
   - Then dashboard screen with:
     - Top nav bar
     - Live match card
     - Stats grid
     - News feed
     - Bottom navigation

---

## 📞 Still Not Working?

If you've tried everything above:

1. Save browser console output (F12 → Console → Right-click → Save)
2. Save Docker logs: `docker-compose logs > logs.txt`
3. Check both files for error messages
4. The issue is likely one of:
   - Browser compatibility
   - Flutter build configuration
   - Docker networking
   - Port already in use

---

**Last Updated:** 2026-07-08
