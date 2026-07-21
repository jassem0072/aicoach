# 🧪 Navigation Testing Guide

## Quick Test (3 Steps)

### 1️⃣ Run Test Script
```bash
cd C:\Users\USER\AiCoach\flutter_front
test_app.bat
```

This will:
- Clean build cache
- Rebuild Docker
- Start container
- Open browser automatically

### 2️⃣ Open Test Dashboard
Double-click: `TEST_NAVIGATION.html`

This opens an interactive test dashboard with:
- Status checker
- Navigation checklist
- Common issues & solutions
- Expected screen content

### 3️⃣ Manual Browser Test
1. Open http://localhost:8080
2. Press F12 (DevTools)
3. Click each bottom nav icon
4. Verify screens switch

---

## 📋 Test Scripts Available

| Script | Purpose |
|--------|---------|
| `test_app.bat` | Full rebuild and test |
| `diagnose_navigation.bat` | Check code structure |
| `show_app_shell.bat` | Display app_shell.dart content |
| `TEST_NAVIGATION.html` | Interactive test dashboard |

---

## ✅ What Should Work

### Navigation Behavior
- ✅ Clicking bottom nav icons switches screens **instantly**
- ✅ No page reload or refresh
- ✅ Selected icon highlights in red
- ✅ Back button doesn't affect tab navigation
- ✅ All 5 tabs work: Hub, Analysis, Match, Coach, News

### Screen Content

#### Hub (Dashboard)
```
✅ Live match card (LIV 2-1 ARS)
✅ Expected Goals (xG 1.84 - 1.12)
✅ AI Player Analysis card
✅ Quick stats grid (3 cards)
✅ News feed (horizontal scroll)
```

#### Analysis
```
✅ Video player placeholder
✅ Animated red scanline (moving up/down)
✅ AI HUD overlays (Peak Velocity, Body Tilt)
✅ Play/Pause controls
✅ 4 performance metric cards
✅ Movement heatmap with pitch
✅ AI coach recommendation panel
✅ Performance trend bar chart
```

#### Match Center
```
✅ Three tabs: Timeline | Stats | Lineups
✅ Match events with timestamps
✅ Player statistics table
✅ Team formations
```

#### Coach
```
✅ Tactical formation board (4-3-3)
✅ 11 player position markers
✅ Formation stats (Attack, Possession, Pressing)
✅ AI drill recommendations (3 drills)
✅ Weekly training schedule
✅ Player fitness overview (4 metrics)
```

#### News
```
✅ Category filter chips (interactive)
✅ Featured hero story with image
✅ Breaking/Exclusive badges
✅ Latest insights (3 news cards)
✅ Live scores ticker
```

---

## ❌ Known Non-Issues (Safe to Ignore)

### Console Warnings (Yellow)
```
- Icon-192.png 404 - SAFE (cosmetic only)
- Icon-512.png 404 - SAFE (cosmetic only)
- Deprecated API warnings - SAFE (code still works)
```

These don't affect navigation!

### Image Loading Issues
```
- via.placeholder.com errors - SAFE (placeholder images)
- Some Unsplash images slow - SAFE (fallback icons work)
```

Navigation still works even if images don't load!

---

## 🚨 Real Problems to Look For

### Navigation Broken
**Symptoms:**
- Clicking tabs does nothing
- Screen stays the same
- Console shows errors

**Check:**
```bash
# Run diagnostic
diagnose_navigation.bat

# Check for errors
docker-compose logs
```

### Blank White Screen
**Symptoms:**
- Nothing loads
- Just white screen

**Solution:**
1. Press F12
2. Look for red errors in Console
3. Check "Network" tab for failed requests

### Old Version Showing
**Symptoms:**
- Changes not visible
- Still shows placeholder screens

**Solution:**
1. Hard refresh: Ctrl+Shift+R
2. Or use: http://127.0.0.1:8080
3. Or clear browser cache

---

## 🔍 Diagnostic Commands

### Check Container Status
```bash
docker ps
# Should show: pitch_sense_app
```

### View Logs
```bash
docker-compose logs -f
# Press Ctrl+C to exit
```

### Verify Code Structure
```bash
diagnose_navigation.bat
# Checks all key files
```

### Show Current app_shell.dart
```bash
show_app_shell.bat
# Displays navigation code
```

---

## 🛠️ Fix Commands

### Container Not Running
```bash
docker-compose up -d
```

### Navigation Broken
```bash
# Full clean rebuild
docker-compose down
flutter clean
flutter pub get
docker-compose build
docker-compose up -d
```

### Cache Issues
```bash
# Clear Flutter cache
flutter clean

# Rebuild
flutter pub get
docker-compose build
```

---

## 📊 Expected Test Results

### diagnose_navigation.bat
```
[OK] IndexedStack found in app_shell.dart
[OK] dashboard_screen.dart exists
[OK] analysis_screen.dart exists
[OK] match_center_screen.dart exists
[OK] coach_screen.dart exists
[OK] news_screen.dart exists
[OK] No Navigator.push found (correct)
[OK] DashboardBody referenced
[OK] AnalysisBody referenced
[OK] MatchCenterBody referenced
[OK] CoachBody referenced
[OK] NewsBody referenced
[OK] Docker container is running
[OK] Server is responding
```

### Browser Console (F12)
```
✅ No RED errors
⚠️ Yellow warnings OK (deprecations)
ℹ️ Blue info messages OK
```

### Navigation Test
```
✅ Hub → Dashboard loads
✅ Analysis → Video player shows
✅ Match → Timeline shows
✅ Coach → Formation board shows
✅ News → Category filters show
✅ Hub → Back to Dashboard
```

---

## 🎯 Success Criteria

**Navigation is working if:**

1. ✅ All 5 bottom nav icons clickable
2. ✅ Screens switch instantly when clicked
3. ✅ Each screen shows unique content
4. ✅ Selected tab highlights in red
5. ✅ No JavaScript errors in console (red text)
6. ✅ Scanline animates in Analysis screen
7. ✅ Category chips work in News screen
8. ✅ No "coming soon" placeholder text

**If ALL above pass = Navigation is WORKING! 🎉**

---

## 📞 Still Having Issues?

### Step 1: Run Full Diagnostic
```bash
cd C:\Users\USER\AiCoach\flutter_front
diagnose_navigation.bat
```

### Step 2: Check Browser Console
1. Open http://localhost:8080
2. Press F12
3. Look at Console tab
4. Copy any RED errors

### Step 3: Check Docker Logs
```bash
docker-compose logs -f
```

### Step 4: Show app_shell.dart
```bash
show_app_shell.bat
```

Look for:
- `IndexedStack` should be present
- No `Navigator.push` calls
- All 5 screen widgets listed

---

## 🚀 Final Test Checklist

Before reporting issues, verify:

- [ ] Docker container is running (`docker ps`)
- [ ] Port 8080 is accessible (not blocked)
- [ ] Browser cache cleared (Ctrl+Shift+R)
- [ ] F12 Console shows no RED errors
- [ ] All 5 tabs are clickable
- [ ] Screens actually switch (not stuck)
- [ ] Content is different on each screen
- [ ] `diagnose_navigation.bat` shows all [OK]

**If all checked = working!** 🎉

---

Run `test_app.bat` to start testing now!
