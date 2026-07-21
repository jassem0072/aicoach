# 🚀 Pitch Sense - Quick Start Guide

Get your dynamic full-stack app running in 2 minutes!

---

## ✅ Prerequisites Check

Run this to verify everything is installed:

```powershell
# Check Node.js
node --version

# Check Flutter
flutter --version

# Check if backend is installed
Test-Path "C:\Users\USER\AiCoach\backend\node_modules"
```

---

## 🎯 Quick Start (3 Steps)

### **Step 1: Start Backend (Terminal 1)**

```bash
cd C:\Users\USER\AiCoach\backend
npm run start:dev
```

✅ **Wait for:** `🚀 Pitch Sense API running on http://localhost:3000`

### **Step 2: Start Flutter (Terminal 2)**

```bash
cd C:\Users\USER\AiCoach\flutter_front
flutter run -d chrome
```

✅ **Wait for:** Chrome browser opens with app

### **Step 3: Test Dynamic Features**

1. **Login Screen** appears
2. Click **"Sign Up"**
3. Fill form:
   - First Name: Test
   - Last Name: User
   - Email: test@example.com
   - Password: Test123456
4. Click **"CREATE ACCOUNT"**
5. **Dashboard loads with REAL DATA!** 🎉

---

## 📊 What You'll See (Dynamic Data)

### **Dashboard Tab:**
- ✅ Live match: LIV 2-1 ARS (from `/matches/live`)
- ✅ Player stats: Pass Accuracy, Distance, Speed (from `/stats/latest`)
- ✅ News feed: 3 articles (from `/news`)

### **News Tab:**
- ✅ Featured story (first article from API)
- ✅ Latest insights (remaining articles)
- ✅ Category filters (All Stories, Tactical, Transfer, Scouting)
- ✅ Click filters to see news update!

### **Other Tabs:**
- Analysis, Match Center, Coach screens (static mockups - optional to connect)

---

## 🧪 Quick Test

Run automated backend tests:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\USER\AiCoach\test-backend.ps1"
```

**Expected:** 11/12 tests pass ✅

---

## 🐛 Troubleshooting

### **"Backend not responding"**

```bash
# Check if running
curl http://localhost:3000/matches/live -UseBasicParsing

# If not, start it
cd C:\Users\USER\AiCoach\backend
npm run start:dev
```

### **"Flutter can't connect to backend"**

**Check:**
1. Backend is running on port 3000 ✅
2. CORS is enabled (check `backend/src/main.ts`) ✅
3. ApiService uses correct URL (`http://localhost:3000`) ✅

### **"Registration fails"**

**Try:**
```powershell
# Test directly
$body = @{
    email = "test@test.com"
    password = "Test123"
    firstName = "Test"
    lastName = "User"
} | ConvertTo-Json

Invoke-WebRequest -Uri "http://localhost:3000/auth/register" `
  -Method POST `
  -Body $body `
  -ContentType "application/json"
```

---

## 📁 Project Structure

```
C:\Users\USER\AiCoach\
├── backend/              # NestJS API (port 3000)
│   ├── src/
│   ├── package.json
│   └── npm run start:dev
│
├── flutter_front/        # Flutter Web App
│   ├── lib/
│   ├── pubspec.yaml
│   └── flutter run -d chrome
│
└── Documentation/
    ├── README.md
    ├── SETUP_GUIDE.md
    ├── TESTING_GUIDE.md
    ├── DYNAMIC_IMPLEMENTATION.md ⭐ NEW
    └── QUICKSTART.md (this file)
```

---

## 🎯 What's Dynamic Now

✅ **Dashboard:**
- Live match data from API
- Player statistics from API
- News feed from API

✅ **News:**
- All articles from API
- Category filtering
- Dynamic time stamps

✅ **Authentication:**
- Registration works
- Login works
- JWT tokens saved

---

## 📞 Need Help?

**Documentation:**
- Full setup: `SETUP_GUIDE.md`
- Testing: `TESTING_GUIDE.md`
- Dynamic features: `DYNAMIC_IMPLEMENTATION.md`
- Complete status: `FINAL_STATUS.md`

**Test Scripts:**
- `test-backend.ps1` - Test all API endpoints
- `start-dev.bat` - Launch both services

---

## ✨ That's It!

You now have a fully functional dynamic app with:
- ✅ Real backend API
- ✅ Dynamic Flutter UI
- ✅ JWT authentication
- ✅ Live data updates
- ✅ Zero overflow errors

**Enjoy your Pitch Sense app!** ⚽🚀
