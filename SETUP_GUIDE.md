# Pitch Sense - Full Stack Setup Guide

Complete setup guide for Pitch Sense football performance tracking app with Flutter frontend and NestJS backend.

---

## 🎯 What's New: Dynamic Features

### ✅ Authentication System
- **Login Screen** - JWT-based authentication
- **Signup Screen** - User registration with validation
- **Session Management** - Persistent login with shared_preferences

### ✅ Backend API (NestJS)
- **Authentication** - Register, Login, JWT tokens
- **User Profiles** - Get/Update user information
- **Stats API** - Track player performance metrics
- **Live Matches** - Real-time match data
- **News Feed** - Dynamic news with category filters

---

## 🚀 Quick Start

### 1. Backend Setup (NestJS API)

```bash
cd backend

# Install dependencies
npm install

# Start development server
npm run start:dev
```

Backend will run on **http://localhost:3000**

**Alternative: Docker**
```bash
cd backend
docker-compose up --build -d
```

### 2. Frontend Setup (Flutter Web)

```bash
cd flutter_front

# Get dependencies
flutter pub get

# Run on Chrome
flutter run -d chrome
```

Flutter app will run on **http://localhost:XXXXX** (Flutter assigns random port)

**Alternative: Docker (for production)**
```bash
cd flutter_front
docker-compose up --build -d
```
App will be on **http://localhost:8080**

---

## 📋 API Endpoints

### Authentication
```
POST /auth/register
Body: { email, password, firstName, lastName }

POST /auth/login
Body: { email, password }
Returns: { access_token, user }
```

### Protected Endpoints (Require Bearer Token)
```
GET /users/profile
PUT /users/profile
GET /stats/latest
GET /stats/all
POST /stats
```

### Public Endpoints
```
GET /matches/live
GET /matches/upcoming
GET /news?category=tactical
```

---

## 🔑 Test Credentials

Create a new account via the signup screen, or use these test endpoints:

**Register:**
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

**Login:**
```bash
curl -X POST http://localhost:3000/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "player@pitchsense.com",
    "password": "password123"
  }'
```

---

## 🛠️ Development Workflow

### Backend Development
```bash
cd backend
npm run start:dev  # Hot reload enabled
```

### Frontend Development
```bash
cd flutter_front
flutter run -d chrome  # Hot reload with 'r' key
```

### Testing Backend API
Use Postman, Insomnia, or curl:
```bash
# Get news
curl http://localhost:3000/news

# Get live match
curl http://localhost:3000/matches/live

# Get profile (requires token)
curl http://localhost:3000/users/profile \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

---

## 📁 Project Structure

```
AiCoach/
├── backend/                 # NestJS API
│   ├── src/
│   │   ├── auth/           # Authentication module
│   │   ├── users/          # User management
│   │   ├── stats/          # Player statistics
│   │   ├── matches/        # Match data
│   │   ├── news/           # News feed
│   │   ├── app.module.ts
│   │   └── main.ts
│   ├── package.json
│   ├── Dockerfile
│   └── docker-compose.yml
│
└── flutter_front/           # Flutter Web App
    ├── lib/
    │   ├── screens/
    │   │   ├── login_screen.dart       ⭐ NEW
    │   │   ├── signup_screen.dart      ⭐ NEW
    │   │   ├── app_shell.dart
    │   │   ├── dashboard_screen.dart
    │   │   ├── analysis_screen.dart
    │   │   ├── coach_screen.dart
    │   │   └── news_screen.dart
    │   ├── services/
    │   │   ├── auth_service.dart       ⭐ NEW
    │   │   └── api_service.dart        ⭐ NEW
    │   ├── config/
    │   └── widgets/
    └── pubspec.yaml
```

---

## 🔄 Making Data Dynamic

### Example: Dynamic Stats in Dashboard

**Before (Static):**
```dart
const StatCard(
  label: 'Pass Accuracy',
  value: '88.4',
  unit: '%',
);
```

**After (Dynamic):**
```dart
FutureBuilder(
  future: ApiService().getLatestStats(),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    final stats = snapshot.data!;
    return StatCard(
      label: 'Pass Accuracy',
      value: stats['passAccuracy'].toString(),
      unit: '%',
    );
  },
)
```

### Example: Dynamic News Feed

```dart
FutureBuilder(
  future: ApiService().getNews(category: 'tactical'),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return CircularProgressIndicator();
    return ListView.builder(
      itemCount: snapshot.data!.length,
      itemBuilder: (context, index) {
        final news = snapshot.data![index];
        return NewsCard(
          imageUrl: news['imageUrl'],
          title: news['title'],
          category: news['category'],
        );
      },
    );
  },
)
```

---

## 🔐 Security Notes

- **JWT Secret**: Change `JWT_SECRET` in `.env` for production
- **CORS**: Update allowed origins in `main.ts` for production domains
- **HTTPS**: Enable HTTPS for production deployments
- **Database**: Switch from SQLite to PostgreSQL for production

---

## 🐛 Troubleshooting

### Backend won't start
```bash
# Check if port 3000 is available
netstat -ano | findstr :3000

# Install dependencies again
cd backend
rm -rf node_modules package-lock.json
npm install
```

### Flutter can't connect to backend
- Ensure backend is running on `http://localhost:3000`
- Check CORS settings in `backend/src/main.ts`
- For Flutter web, use `localhost` not `127.0.0.1`

### "Authorization required" errors
- Make sure you're logged in
- Token is stored in SharedPreferences
- Check AuthService.authHeaders includes Bearer token

---

## 📦 Production Deployment

### Backend (Railway/Render/Fly.io)
1. Push code to GitHub
2. Connect to hosting platform
3. Set environment variables (JWT_SECRET, DATABASE_URL)
4. Deploy

### Frontend (Vercel/Netlify)
1. Build Flutter web: `flutter build web`
2. Deploy `build/web` folder
3. Update API_BASE_URL to production backend

---

## 🎨 Next Steps

1. **Connect real data** - Replace mock data in services
2. **Add more endpoints** - Training plans, coach feedback, etc.
3. **Real-time features** - WebSocket for live match updates
4. **Analytics dashboard** - Charts for performance trends
5. **Social features** - Team sharing, leaderboards

---

## 📞 Support

- Backend API Docs: http://localhost:3000/api (add Swagger)
- Flutter Docs: https://flutter.dev
- NestJS Docs: https://nestjs.com

**Happy coding! ⚽🚀**
