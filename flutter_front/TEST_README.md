# 🧪 Testing Scripts - Quick Guide

## 🎯 Choose Your Test

| Script | When to Use | Time |
|--------|-------------|------|
| **QUICK_TEST.bat** | Fast check if navigation works | 10 sec |
| **test_app.bat** | Full rebuild + test | 2-3 min |
| **diagnose_navigation.bat** | Detailed code check | 30 sec |
| **TEST_NAVIGATION.html** | Interactive visual test | Manual |

---

## ⚡ Quick Start (10 seconds)

```bash
QUICK_TEST.bat
```

This will:
1. ✅ Check if IndexedStack is in code
2. ✅ Verify all 5 screen files exist
3. ✅ Check Docker container status
4. ✅ Test server response
5. 🌐 Open browser + test dashboard

**If everything passes → navigation is working!**

---

## 🔄 Full Test (2-3 minutes)

```bash
test_app.bat
```

This will:
1. Stop Docker
2. Clean Flutter cache
3. Get dependencies
4. Analyze code
5. Build Docker image
6. Start container
7. Open browser

**Use this for a complete rebuild and test.**

---

## 🔍 Diagnostic (30 seconds)

```bash
diagnose_navigation.bat
```

This will:
- Check app_shell.dart structure
- Verify screen files
- Check for Navigator.push (bad)
- Verify widget names
- Check Docker status
- Show key code sections

**Use this to find what's wrong.**

---

## 🎨 Interactive Test (Manual)

**Double-click:** `TEST_NAVIGATION.html`

Features:
- ✅ Live status checker
- ✅ Interactive checklist
- ✅ Common issues guide
- ✅ Expected screen content
- ✅ App preview iframe
- ✅ Docker commands

**Use this for guided manual testing.**

---

## 🚨 If Navigation Doesn't Work

### Step 1: Run Quick Test
```bash
QUICK_TEST.bat
```

Look for [FAIL] messages.

### Step 2: Check Browser Console
1. Open http://localhost:8080
2. Press F12
3. Look for RED errors in Console tab

### Step 3: Run Diagnostic
```bash
diagnose_navigation.bat
```

Check if all shows [OK].

### Step 4: Full Rebuild
```bash
test_app.bat
```

This cleans everything and rebuilds.

---

## ✅ What "Working" Looks Like

### In Browser
1. Click "Hub" → Shows dashboard
2. Click "Analysis" → Shows video player
3. Click "Match" → Shows timeline
4. Click "Coach" → Shows formation
5. Click "News" → Shows filters
6. All switches are INSTANT
7. No console errors (F12)

### In Quick Test
```
[PASS] IndexedStack found
[PASS] All 5 screen files exist
[PASS] Docker container is running
[PASS] Server is responding
```

### In Browser Console (F12)
```
No RED errors (errors are bad)
Yellow warnings OK (deprecations)
Blue info OK (informational)
```

---

## 📋 Test Checklist

Run through this in order:

- [ ] Run `QUICK_TEST.bat`
- [ ] All tests show [PASS]
- [ ] Browser opens automatically
- [ ] App loads at localhost:8080
- [ ] Press F12, check Console
- [ ] No RED errors in console
- [ ] Click "Analysis" tab
- [ ] Video player appears
- [ ] Scanline animates
- [ ] Click "Coach" tab
- [ ] Formation board shows
- [ ] Click "News" tab
- [ ] Category filters show
- [ ] Click "Hub" tab
- [ ] Back to dashboard

**If all checked = WORKING! 🎉**

---

## 🛠️ Common Fixes

### "Container not running"
```bash
docker-compose up -d
```

### "Old version showing"
```
Press Ctrl+Shift+R (hard refresh)
Or use: http://127.0.0.1:8080
```

### "Blank screen"
```bash
# Check logs
docker-compose logs

# Rebuild
docker-compose down
docker-compose build
docker-compose up -d
```

### "Navigation not switching"
```bash
# Full rebuild
test_app.bat
```

---

## 📊 Understanding Test Results

### QUICK_TEST.bat Output

```
[PASS] = Good ✅
[FAIL] = Problem ❌
[WARN] = Check manually ⚠️
```

### diagnose_navigation.bat Output

```
[OK] = Correct ✅
[ERROR] = Fix needed ❌
[WARNING] = Minor issue ⚠️
```

### Browser Console (F12)

```
🔴 Red = Error (fix needed)
🟡 Yellow = Warning (safe to ignore)
🔵 Blue = Info (just information)
```

---

## 🎯 Quick Decision Tree

```
Is navigation working?
├─ YES → Great! Use app normally
└─ NO
   ├─ Run QUICK_TEST.bat
   ├─ Any [FAIL]?
   │  ├─ YES → Run diagnose_navigation.bat
   │  └─ NO → Check browser console (F12)
   └─ Still broken?
      └─ Run test_app.bat (full rebuild)
```

---

## 📞 Still Need Help?

1. Run: `diagnose_navigation.bat`
2. Copy all output
3. Open browser to http://localhost:8080
4. Press F12
5. Copy Console errors (red text)
6. Check Docker logs: `docker-compose logs`

Provide all three outputs for troubleshooting.

---

## 🚀 Start Testing Now!

```bash
# Quick check (10 seconds)
QUICK_TEST.bat

# OR full rebuild (3 minutes)
test_app.bat

# OR open test dashboard
start TEST_NAVIGATION.html
```

Good luck! 🎉
