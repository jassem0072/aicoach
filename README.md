# ⚽ Pitch Sense - Elite Football Performance Tracking

Full-stack football analytics app with Flutter Web frontend and NestJS backend.

![Status](https://img.shields.io/badge/status-ready-green)
![Frontend](https://img.shields.io/badge/frontend-Flutter%20Web-blue)
![Backend](https://img.shields.io/badge/backend-NestJS-red)
![Database](https://img.shields.io/badge/database-SQLite-lightgrey)

---

## 🚀 Quick Start

### One-Command Launch (Windows)

```cmd
start-dev.bat
```

This will:
1. Start the NestJS backend on port 3000
2. Wait 10 seconds
3. Start Flutter web app in Chrome

### Manual Launch

**Terminal 1 - Backend:**
```bash
cd backend
npm run start:dev
```

**Terminal 2 - Frontend:**
```bash
cd flutter_front
flutter run -d chrome
```

---

## ✨ Features

### **Authentication**
- ✅ JWT-based login/signup
- ✅ Session persistence
- ✅ Password hashing with bcrypt

### **Screens**
- ✅ **Dashboard** - Live matches, AI insights, performance stats
- ✅ **Analysis** - Video player with AI tracking, heatmaps, recommendations
- ✅ **Match Center** - Timeline, statistics, lineups
- ✅ **Coach** - Formation board, drills, schedules
- ✅ **News** - Dynamic feed with category filters

### **Backend API**
- ✅ 11 RESTful endpoints
- ✅ Authentication (register, login)
- ✅ User profiles
- ✅ Player statistics
- ✅ Live match data
- ✅ News feed

---

## 📱 Screenshots

### Login Screen
Beautiful glassmorphic login with email/password validation

### Dashboard
Live match tracking, AI player analysis, quick stats, news intelligence feed

### Analysis
Video playback with AI overlays, performance metrics grid, movement heatmap

---

## 🏗️ Tech Stack

### **Frontend**
- **Flutter 3.x** - Cross-platform framework (Web)
- **Kinetic Noir Design** - Custom dark theme with glassmorphism
- **HTTP** - API communication
- **SharedPreferences** - Session storage

### **Backend**
- **NestJS 10** - Progressive Node.js framework
- **TypeORM** - Database ORM
- **Passport JWT** - Authentication
- **SQLite** - Development database (PostgreSQL ready)
- **Bcrypt** - Password hashing

---

## 📚 Documentation

- **[SETUP_GUIDE.md](./SETUP_GUIDE.md)** - Detailed setup and API docs
- **[PROJECT_SUMMARY.md](./PROJECT_SUMMARY.md)** - Complete implementation overview
- **[backend/README.md](./backend/README.md)** - Backend API documentation

---

## 🔑 Test Account

**Create your own account via the signup screen!**

Or use the API:
```bash
curl -X POST http://localhost:3000/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "player@pitchsense.com",
    "password": "password123",
    "firstName": "Mohamed",
    "lastName": "Salah"
  }'
```

---

## 📁 Project Structure

```
AiCoach/
├── backend/              # NestJS API (Port 3000)
│   ├── src/
│   │   ├── auth/        # JWT authentication
│   │   ├── users/       # User management
│   │   ├── stats/       # Player statistics
│   │   ├── matches/     # Match data
│   │   └── news/        # News feed
│   └── pitch_sense.db   # SQLite database
│
├── flutter_front/        # Flutter Web App
│   ├── lib/
│   │   ├── screens/     # 7 screens (5 main + auth)
│   │   ├── services/    # Auth & API services
│   │   ├── widgets/     # Reusable components
│   │   └── config/      # Theme & colors
│   └── web/
│
├── start-dev.bat         # Quick launcher
├── SETUP_GUIDE.md        # Detailed setup
└── PROJECT_SUMMARY.md    # Implementation overview
```

---

## 🔄 API Endpoints

### **Public**
- `GET /matches/live` - Get live match data
- `GET /matches/upcoming` - Get upcoming matches  
- `GET /news` - Get news feed (with category filter)

### **Authentication**
- `POST /auth/register` - Create account
- `POST /auth/login` - Sign in (returns JWT)

### **Protected** (Requires Bearer Token)
- `GET /users/profile` - Get user data
- `PUT /users/profile` - Update profile
- `GET /stats/latest` - Get latest stats
- `GET /stats/all` - Get stats history
- `POST /stats` - Record new stats

---

## 🎯 Current Status

✅ **Login & Signup** - Complete with validation  
✅ **JWT Authentication** - Fully working  
✅ **All 5 Screens** - Implemented with Kinetic Noir design  
✅ **Backend API** - 11 endpoints, SQLite database  
✅ **Navigation** - IndexedStack, no overflows  
🟡 **UI-API Connection** - Services ready, needs integration  

---

## 🚧 Next Steps

1. **Connect Dashboard to API** - Replace static data with FutureBuilder
2. **Dynamic News Feed** - Connect to backend news endpoint
3. **Stats Tracking** - Save player stats to database
4. **Real-time Updates** - WebSocket for live match data
5. **Production Deploy** - Railway/Vercel deployment

---

## 🛠️ Development

### **Install Dependencies**

```bash
# Backend
cd backend
npm install

# Frontend
cd flutter_front
flutter pub get
```

### **Database**

SQLite database auto-creates on first run at `backend/pitch_sense.db`

To reset:
```bash
cd backend
del pitch_sense.db
npm run start:dev  # Will recreate
```

### **Environment Variables**

Edit `backend/.env`:
```env
PORT=3000
JWT_SECRET=your-super-secret-key-change-me
JWT_EXPIRATION=7d
```

---

## 🐛 Troubleshooting

**Backend won't start:**
```bash
cd backend
rm -rf node_modules package-lock.json
npm install
```

**Flutter errors:**
```bash
cd flutter_front
flutter clean
flutter pub get
```

**Port 3000 in use:**
```bash
# Windows
netstat -ano | findstr :3000
taskkill /PID <PID> /F
```

---

## 📞 Support

For issues or questions, see:
- `SETUP_GUIDE.md` - Detailed setup instructions
- `PROJECT_SUMMARY.md` - Complete implementation details
- Backend logs - Check terminal running `npm run start:dev`
- Flutter logs - Check terminal running `flutter run`

---

## 📄 License

MIT License - Free to use and modify

---

## 🎉 Credits

Built with:
- Flutter by Google
- NestJS by Kamil Myśliwiec
- TypeORM
- Passport.js

**Design System:** Kinetic Noir - Custom dark theme with glassmorphism effects

---

**Ready to track elite performance! ⚽🚀**
