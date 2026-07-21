# 🧪 Pitch Sense - Testing Guide

Complete guide for testing the Pitch Sense full-stack application.

---

## 🚀 Quick Test (Backend Only)

Run this command to test if the backend API is working:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\USER\AiCoach\test-backend.ps1"
```

**Expected Result:** All tests should pass ✅

---

## 📋 Test Scenarios

### **Scenario 1: Backend API Health Check**

**Objective:** Verify backend is running and responding

**Steps:**
```powershell
# Test 1: Check if backend is running
curl http://localhost:3000/matches/live -UseBasicParsing

# Expected: 200 OK with match data
```

**Expected Output:**
```json
{
  "id":"1",
  "homeTeam":"LIV",
  "awayTeam":"ARS",
  "homeScore":2,
  "awayScore":1,
  "minute":64,
  "isLive":true,
  "league":"PREMIER LEAGUE",
  "xG":{"home":1.84,"away":1.12}
}
```

---

### **Scenario 2: User Registration Flow**

**Objective:** Test user account creation

**Steps:**
```powershell
# Register new user
$body = @{
    email = "newplayer@test.com"
    password = "SecurePass123"
    firstName = "John"
    lastName = "Doe"
} | ConvertTo-Json

curl -X POST http://localhost:3000/auth/register `
  -H "Content-Type: application/json" `
  -Body $body `
  -UseBasicParsing
```

**Expected Output:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1...",
  "user": {
    "id": "uuid-here",
    "email": "newplayer@test.com",
    "firstName": "John",
    "lastName": "Doe"
  }
}
```

**Validation Checks:**
- ✅ Status: 200 or 201
- ✅ Response contains `access_token`
- ✅ Response contains `user` object
- ✅ User email matches input

---

### **Scenario 3: User Login Flow**

**Objective:** Test authentication with existing account

**Steps:**
```powershell
# Login with credentials
$loginBody = @{
    email = "newplayer@test.com"
    password = "SecurePass123"
} | ConvertTo-Json

curl -X POST http://localhost:3000/auth/login `
  -H "Content-Type: application/json" `
  -Body $loginBody `
  -UseBasicParsing
```

**Expected Output:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1...",
  "user": {
    "id": "uuid-here",
    "email": "newplayer@test.com",
    "firstName": "John",
    "lastName": "Doe"
  }
}
```

---

### **Scenario 4: Protected Endpoint Access**

**Objective:** Test JWT authentication on protected routes

**Steps:**
```powershell
# Save token from login response
$token = "YOUR_TOKEN_HERE"

# Access protected endpoint
curl http://localhost:3000/users/profile `
  -H "Authorization: Bearer $token" `
  -UseBasicParsing
```

**Expected Output:**
```json
{
  "id": "uuid-here",
  "email": "newplayer@test.com",
  "firstName": "John",
  "lastName": "Doe",
  "position": null,
  "teamName": null,
  "isPremium": false,
  "createdAt": "2026-07-11T...",
  "updatedAt": "2026-07-11T..."
}
```

---

### **Scenario 5: News Feed Retrieval**

**Objective:** Test public API endpoints

**Steps:**
```powershell
# Get all news
curl http://localhost:3000/news -UseBasicParsing

# Get filtered news
curl "http://localhost:3000/news?category=tactical" -UseBasicParsing
```

**Expected:** Array of news articles with image URLs, titles, categories

---

### **Scenario 6: Flutter App - Signup**

**Objective:** Test full authentication flow in the UI

**Prerequisites:** Flutter app must be running

**Steps:**
1. Open Flutter app in browser
2. Should see **Login Screen**
3. Click **"Sign Up"** link at bottom
4. Fill form:
   - First Name: `Test`
   - Last Name: `Player`
   - Email: `testplayer@gmail.com`
   - Password: `Test123456`
5. Click **"CREATE ACCOUNT"** button

**Expected Results:**
- ✅ Form validates inputs
- ✅ No error messages appear
- ✅ Redirects to **Dashboard** screen
- ✅ Shows live match, stats, news feed

**Failure Cases to Test:**
- Empty fields → "Please enter..." error
- Invalid email → "Please enter a valid email"
- Short password → "Password must be at least 6 characters"
- Duplicate email → "Email already exists"

---

### **Scenario 7: Flutter App - Login**

**Objective:** Test login with existing account

**Steps:**
1. Open Flutter app
2. On Login Screen, enter:
   - Email: `testplayer@gmail.com`
   - Password: `Test123456`
3. Click **"SIGN IN"**

**Expected Results:**
- ✅ Loading indicator appears briefly
- ✅ Redirects to Dashboard
- ✅ User stays logged in (session persists)

---

### **Scenario 8: Flutter App - Navigation**

**Objective:** Test tab switching

**Steps:**
1. In Dashboard, click each bottom nav tab:
   - **Hub** → Dashboard with live match
   - **Analysis** → Video player, metrics, heatmap
   - **Match** → Timeline/Stats/Lineups tabs
   - **Coach** → Formation board, drills
   - **News** → Category filters, articles

**Expected Results:**
- ✅ Each tab loads instantly (no flicker)
- ✅ No overflow errors (yellow/black stripes)
- ✅ Content renders correctly
- ✅ Icons highlight on active tab

---

### **Scenario 9: Error Handling**

**Objective:** Test error scenarios

**Test Cases:**

**A. Wrong Password**
```powershell
$wrongPass = @{
    email = "testplayer@gmail.com"
    password = "WrongPassword"
} | ConvertTo-Json

curl -X POST http://localhost:3000/auth/login `
  -H "Content-Type: application/json" `
  -Body $wrongPass
```
**Expected:** 401 Unauthorized

**B. Duplicate Email**
```powershell
# Try to register with existing email
$dupEmail = @{
    email = "testplayer@gmail.com"
    password = "AnotherPass"
    firstName = "Another"
    lastName = "User"
} | ConvertTo-Json

curl -X POST http://localhost:3000/auth/register `
  -H "Content-Type: application/json" `
  -Body $dupEmail
```
**Expected:** 409 Conflict - "Email already exists"

**C. Missing Token**
```powershell
# Try to access protected route without token
curl http://localhost:3000/users/profile -UseBasicParsing
```
**Expected:** 401 Unauthorized

---

## 🔍 Automated Test Scripts

### **Full Backend Test Suite**
```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\USER\AiCoach\test-backend.ps1"
```

**Tests Run:**
1. ✅ Backend connectivity
2. ✅ Public endpoints (matches, news)
3. ✅ User registration
4. ✅ User login
5. ✅ Protected endpoints with JWT
6. ✅ Error handling (duplicate email, wrong password)

**Expected:** 12+ tests, all passing

---

### **Full Stack Integration Test**
```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\USER\AiCoach\test-fullstack.ps1"
```

**Tests Run:**
1. ✅ Environment checks (Node, Flutter, npm)
2. ✅ Project structure validation
3. ✅ Backend dependencies installed
4. ✅ Backend service running
5. ✅ API endpoint functionality
6. ✅ Authentication flow
7. ✅ Error handling
8. ✅ Frontend files exist
9. ✅ Database created

**Expected:** 30+ tests

---

## 🐛 Troubleshooting Test Failures

### **Backend Not Responding**

**Symptom:** `net::ERR_FAILED` or "Cannot reach port 3000"

**Solution:**
```bash
cd C:\Users\USER\AiCoach\backend
npm run start:dev
```

Wait for: `🚀 Pitch Sense API running on http://localhost:3000`

---

### **Registration Returns 500 Error**

**Symptom:** `Error: data and salt arguments required`

**Cause:** bcrypt is receiving undefined values

**Solution:**
- Check auth.controller.ts has validation decorators
- Ensure request body is properly formatted
- Backend should auto-reload after file changes

---

### **CORS Errors in Flutter**

**Symptom:** `Access-Control-Allow-Origin` error

**Solution:**
1. Check `backend/src/main.ts` has:
```typescript
app.enableCors({
  origin: true,
  credentials: true,
});
```
2. Restart backend after changes

---

### **Token Not Working**

**Symptom:** 401 on protected routes despite having token

**Checks:**
- Token format: `Bearer eyJhbGciOiJIU...`
- Token not expired (7 days default)
- Authorization header included

**Fix:**
```powershell
# Get new token
curl -X POST http://localhost:3000/auth/login `
  -H "Content-Type: application/json" `
  -Body '{"email":"test@test.com","password":"Test123"}'
```

---

### **Flutter Can't Connect**

**Symptom:** Flutter shows error but backend is running

**Solution:**
1. Check backend logs for CORS config
2. Verify Flutter is using correct URL
3. Check `lib/services/api_service.dart` baseUrl
4. Try restarting Flutter: `flutter run -d chrome`

---

## ✅ Test Completion Checklist

Before considering implementation complete, verify:

- [ ] Backend starts without errors
- [ ] All public endpoints return 200
- [ ] User can register successfully
- [ ] User can login successfully
- [ ] Protected endpoints work with JWT
- [ ] Error cases return correct status codes
- [ ] Flutter app loads without errors
- [ ] Signup screen works in UI
- [ ] Login screen works in UI
- [ ] All 5 tabs navigate correctly
- [ ] No overflow errors in UI
- [ ] Database file created
- [ ] Session persists after refresh

---

## 📊 Expected Test Results

| Test Category | Tests | Expected Pass Rate |
|---------------|-------|-------------------|
| Environment | 3 | 100% |
| Project Structure | 6 | 100% |
| Backend Dependencies | 7 | 100% |
| API Endpoints | 4 | 100% |
| Authentication | 4 | 100% |
| Protected Routes | 3 | 100% |
| Error Handling | 2 | 100% |
| Frontend Files | 8 | 100% |
| **TOTAL** | **37** | **100%** |

---

## 🎯 Success Criteria

**Backend:**
- ✅ All API tests pass
- ✅ Database created
- ✅ No 500 errors

**Frontend:**
- ✅ App loads
- ✅ Signup works
- ✅ Login works
- ✅ Navigation works
- ✅ No overflow errors

**Integration:**
- ✅ Flutter can call backend APIs
- ✅ CORS configured correctly
- ✅ Tokens work end-to-end

---

**Ready to test!** Run the scripts and verify everything works! 🚀
