# 🚀 Quick Start Guide - Pitch Sense

## ⚡ Fastest Way to Run

### Using Docker (Recommended)

**Windows:**
```bash
# Double-click this file or run in terminal:
docker-build.bat
```

**Linux/Mac:**
```bash
docker-compose up --build
```

**Access the app:**
Open your browser to **http://localhost:8080**

---

## 📋 Prerequisites

Choose ONE method:

### Method 1: Docker (Easier)
- ✅ [Docker Desktop](https://www.docker.com/products/docker-desktop) installed
- ✅ That's it!

### Method 2: Local Development
- ✅ [Flutter SDK](https://flutter.dev/docs/get-started/install) installed
- ✅ Chrome browser installed

---

## 🏃 Running the App

### Option A: Docker + Windows Batch Script
```bash
# One command to build and run everything
docker-build.bat
```

### Option B: Docker Compose (Any OS)
```bash
# Build and start
docker-compose up --build

# Stop
docker-compose down

# View logs
docker-compose logs -f
```

### Option C: Flutter Local Development
```bash
# Install dependencies
flutter pub get

# Run in Chrome
flutter run -d chrome

# Or build for production
flutter build web --release
```

---

## 🎯 What You'll See

### 1. **Dashboard Screen** (Default)
- Live match card with scores and xG stats
- AI-powered player analysis card
- Quick stats grid (Pass accuracy, Distance, Speed)
- Intelligence news feed carousel
- Bottom navigation bar

### 2. **Match Center Screen** (Tap "Match" in nav)
- Live scoreboard with team crests
- **Timeline Tab**: Goals, cards, substitutions
- **Stats Tab**: Possession, shots, xG charts
- **Lineups Tab**: Team formations

### 3. **Design Features**
- Dark brutalist theme ("Kinetic Noir")
- Glass morphism effects
- Hover animations
- Responsive layout

---

## 🔧 Common Issues & Solutions

### Issue: Docker build fails
```bash
# Solution: Pull Flutter image first
docker pull ghcr.io/cirruslabs/flutter:stable

# Then rebuild
docker-compose build --no-cache
```

### Issue: Port 8080 already in use
```bash
# Solution 1: Stop other services on port 8080

# Solution 2: Change port in docker-compose.yml
# Edit the ports section:
ports:
  - "3000:80"  # Change 8080 to 3000
```

### Issue: "flutter: command not found"
```bash
# Solution: Install Flutter SDK
# Windows: Use installer from flutter.dev
# Mac: brew install flutter
# Linux: Follow docs at flutter.dev/docs/get-started/install
```

### Issue: White screen in browser
```bash
# Solution: Clear browser cache and hard reload
# Chrome: Ctrl+Shift+R (Windows) or Cmd+Shift+R (Mac)

# Or rebuild the app
flutter clean
flutter pub get
flutter run -d chrome
```

---

## 📁 Project Files Overview

```
flutter_front/
├── 📄 docker-build.bat          ← Windows: Double-click to run!
├── 📄 docker-compose.yml        ← Docker configuration
├── 📄 Dockerfile                ← Docker build instructions
├── 📄 pubspec.yaml              ← Flutter dependencies
├── 📂 lib/
│   ├── main.dart                ← App entry point
│   ├── 📂 screens/              ← App pages
│   ├── 📂 widgets/              ← Reusable components
│   ├── 📂 config/               ← Theme & colors
│   └── 📂 models/               ← Data structures
├── 📂 web/                      ← Web-specific files
└── 📂 assets/                   ← Images & resources
```

---

## 🎨 Customization Quick Guide

### Change Primary Color
Edit `lib/config/colors.dart`:
```dart
static const Color primaryContainer = Color(0xFFE61919); // Change this
```

### Change App Title
Edit `lib/main.dart`:
```dart
title: 'Pitch Sense', // Change this
```

### Add New Screen
1. Create file: `lib/screens/your_screen.dart`
2. Add to navigation in `lib/widgets/bottom_nav_bar.dart`
3. Import and route in parent screen

---

## 🔄 Development Workflow

### 1. Make Changes
```bash
# Edit files in lib/ directory
# Changes auto-reload in Flutter
```

### 2. Test Locally
```bash
flutter run -d chrome
# Press 'r' for hot reload
# Press 'R' for hot restart
```

### 3. Build for Production
```bash
flutter build web --release
```

### 4. Deploy with Docker
```bash
docker-compose up --build
```

---

## 📊 What's Included

### ✅ Implemented
- Dashboard with live match data
- Match center with tabs (Timeline, Stats, Lineups)
- Glass morphism design system
- Brutalist "Kinetic Noir" theme
- Responsive layout (mobile-first)
- Docker deployment ready
- Nginx web server
- Production optimizations

### ⏳ Coming Soon
- Real API integration
- User authentication
- Push notifications
- Player comparisons
- Video highlights
- Offline mode

---

## 🚢 Deployment Options

### 1. Docker Hub
```bash
docker tag pitch_sense yourusername/pitch_sense
docker push yourusername/pitch_sense
```

### 2. AWS (ECS/Fargate)
```bash
# Push to ECR
aws ecr get-login-password | docker login --username AWS --password-stdin
docker push your-registry/pitch_sense
```

### 3. Google Cloud Run
```bash
gcloud run deploy pitch-sense --image gcr.io/your-project/pitch_sense
```

### 4. Netlify/Vercel (Static)
```bash
# Build static files
flutter build web

# Deploy the build/web folder
```

---

## 💡 Pro Tips

1. **Hot Reload**: Press `r` in terminal during `flutter run` for instant updates
2. **DevTools**: Press `v` to open Flutter DevTools for debugging
3. **Logs**: Use `docker-compose logs -f` to debug Docker issues
4. **Performance**: Use `flutter build web --release` for production builds
5. **Cache**: Run `flutter clean` if you encounter weird build issues

---

## 📚 Learn More

### Documentation
- 📖 [Flutter Documentation](https://flutter.dev/docs)
- 🐳 [Docker Documentation](https://docs.docker.com)
- 🎨 [Material Design 3](https://m3.material.io)

### Tutorials
- [Flutter Web Tutorial](https://flutter.dev/docs/get-started/web)
- [Docker for Beginners](https://docker-curriculum.com)
- [Flutter State Management](https://flutter.dev/docs/development/data-and-backend/state-mgmt/intro)

---

## 🆘 Need Help?

1. **Check logs**: `docker-compose logs -f`
2. **Read error messages**: Flutter provides helpful error messages
3. **Google the error**: Most Flutter errors have Stack Overflow answers
4. **Check documentation**: Refer to DOCKER_SETUP.md and PROJECT_OVERVIEW.md

---

## ✅ Success Checklist

- [ ] Docker Desktop installed and running
- [ ] Ran `docker-build.bat` or `docker-compose up --build`
- [ ] Opened http://localhost:8080 in browser
- [ ] Can see the dashboard with match card
- [ ] Bottom navigation works
- [ ] Can navigate to Match Center screen
- [ ] Tabs switch correctly (Timeline, Stats, Lineups)

**All checked?** 🎉 You're ready to go!

---

**Questions?** Check the other documentation files:
- `README.md` - Project overview
- `DOCKER_SETUP.md` - Detailed Docker guide
- `PROJECT_OVERVIEW.md` - Complete project documentation

**Happy coding! 🚀**
