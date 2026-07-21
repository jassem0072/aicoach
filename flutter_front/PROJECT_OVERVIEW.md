# Pitch Sense - Flutter Football Analytics App

## 📋 Project Overview

**Pitch Sense** is a high-performance football analytics application built with Flutter, featuring a brutalist "Kinetic Noir" design system. The app provides real-time match data, AI-powered player analysis, and comprehensive statistics for football enthusiasts and professionals.

## 🎨 Design System - Kinetic Noir

The application implements a distinctive **High-Contrast Brutalist** design language:

### Color Palette
- **Primary (Red)**: `#E61919` - Critical actions, branding
- **Secondary (Yellow)**: `#F0E000` - Secondary CTAs, highlights
- **Background**: `#131313` - Deep black base
- **Surface**: Various shades from `#0E0E0E` to `#353535`
- **Typography**: Archivo Narrow (exclusive font)

### Design Principles
- ✅ Zero border radius (sharp corners)
- ✅ No soft shadows (tonal layering instead)
- ✅ High contrast (WCAG AAA compliant)
- ✅ Glass morphism effects
- ✅ Brutalist aesthetic with technical precision

## 📁 Project Structure

```
flutter_front/
├── lib/
│   ├── main.dart                      # App entry point
│   ├── config/
│   │   ├── colors.dart               # Color constants
│   │   └── theme.dart                # Theme configuration
│   ├── screens/
│   │   ├── dashboard_screen.dart     # Main dashboard
│   │   └── match_center_screen.dart  # Live match details
│   ├── widgets/
│   │   ├── glass_card.dart           # Reusable glass card
│   │   ├── stat_card.dart            # Statistics display
│   │   ├── news_card.dart            # News article card
│   │   └── bottom_nav_bar.dart       # Navigation bar
│   └── models/
│       ├── match.dart                # Match data model
│       ├── player.dart               # Player data model
│       └── news_item.dart            # News item model
├── web/
│   ├── index.html                    # Web entry point
│   └── manifest.json                 # PWA manifest
├── assets/
│   └── images/                       # Image assets
├── Dockerfile                        # Docker configuration
├── docker-compose.yml                # Docker Compose setup
├── nginx.conf                        # Nginx server config
├── pubspec.yaml                      # Dependencies
├── build.bat                         # Local build script
├── docker-build.bat                  # Docker build script
├── README.md                         # Quick start guide
├── DOCKER_SETUP.md                   # Docker documentation
└── PROJECT_OVERVIEW.md               # This file
```

## 🚀 Features

### Implemented Features

#### 1. Dashboard Screen
- **Live Match Card**: Real-time match scores with xG stats
- **AI Insights**: Player performance analysis
- **Quick Stats Grid**: Pass accuracy, distance, top speed
- **Intelligence Feed**: Horizontal scrolling news carousel
- **Bottom Navigation**: 5-item nav bar (Hub, Analysis, Match, Coach, News)

#### 2. Match Center Screen
- **Live Scoreboard**: Team crests, scores, match time
- **Timeline Tab**: Match events (goals, cards, substitutions)
- **Stats Tab**: Possession, shots, corners, xG visualization
- **Lineups Tab**: Team formations and player lists
- **Tab Navigation**: Smooth switching between views

#### 3. Design Components
- **Glass Card Widget**: Backdrop blur effect with hover states
- **Stat Card Widget**: Progress bars with animated fills
- **News Card Widget**: Image overlay with category tags
- **Bottom Nav Bar**: Icon-based navigation with active states

### Upcoming Features
- [ ] User authentication
- [ ] Real-time data integration via API
- [ ] Player comparison tools
- [ ] Team performance analytics
- [ ] Video highlights integration
- [ ] Push notifications for live events
- [ ] Dark/Light theme toggle (currently dark only)
- [ ] Offline mode with cached data

## 🔧 Technology Stack

### Core Technologies
- **Flutter**: `>=3.0.0` - Cross-platform framework
- **Dart**: `>=3.0.0` - Programming language

### Key Dependencies
```yaml
dependencies:
  google_fonts: ^6.1.0           # Archivo Narrow typography
  flutter_svg: ^2.0.9            # SVG support
  http: ^1.1.0                   # API calls
  provider: ^6.1.1               # State management
  intl: ^0.19.0                  # Internationalization
  cached_network_image: ^3.3.1   # Image caching
```

### Infrastructure
- **Docker**: Containerization
- **Nginx**: Web server (Alpine Linux)
- **Docker Compose**: Multi-container orchestration

## 🐳 Docker Setup

### Quick Start

```bash
# Build and run with Docker Compose
docker-compose up --build

# Or use the Windows batch script
docker-build.bat
```

Access at: **http://localhost:8080**

### Docker Architecture

**Multi-Stage Build Process:**

1. **Stage 1 - Build**
   - Base: `ghcr.io/cirruslabs/flutter:stable`
   - Installs dependencies with `flutter pub get`
   - Builds web app with `flutter build web --release`

2. **Stage 2 - Serve**
   - Base: `nginx:alpine`
   - Copies built web files to nginx html directory
   - Configures gzip compression
   - Optimizes cache headers

### Configuration Files

- **Dockerfile**: Multi-stage build definition
- **docker-compose.yml**: Service orchestration
- **nginx.conf**: Server configuration
- **.dockerignore**: Excludes unnecessary files from build

## 💻 Local Development

### Prerequisites
1. Flutter SDK `>=3.0.0`
2. Chrome browser (for web development)
3. Android Studio / VS Code (optional)

### Setup Steps

```bash
# 1. Install dependencies
flutter pub get

# 2. Run in Chrome
flutter run -d chrome

# 3. Or use the build script
build.bat

# 4. Build for production
flutter build web --release
```

### Development Workflow

1. **Edit code** in `lib/` directory
2. **Hot reload** (press `r` in terminal)
3. **Full restart** (press `R` in terminal)
4. **Test on device** with `flutter run -d [device]`

## 📱 Platform Support

| Platform | Status | Notes |
|----------|--------|-------|
| Web | ✅ Ready | Primary platform, Docker-optimized |
| Android | ⚠️ Untested | Should work with minimal changes |
| iOS | ⚠️ Untested | Requires Mac for testing |
| Windows | ⚠️ Untested | Desktop support possible |
| macOS | ⚠️ Untested | Desktop support possible |
| Linux | ⚠️ Untested | Desktop support possible |

## 🎯 API Integration (Future)

### Planned Endpoints

```
GET  /api/matches              # List matches
GET  /api/matches/detail/:id    # Match details
GET  /api/players              # List players
GET  /api/players/:id          # Player details
GET  /api/stats/:matchId       # Match statistics
GET  /api/news                 # News feed
POST /api/auth/login           # Authentication
```

### Data Models

Already implemented:
- `Match` - Match data with scores and xG
- `Player` - Player stats and performance
- `NewsItem` - News articles with categories

## 🔐 Security Considerations

### Current State
- ⚠️ HTTP only (no SSL)
- ⚠️ No authentication
- ⚠️ No API rate limiting

### Production Requirements
- [ ] HTTPS with SSL certificates
- [ ] JWT-based authentication
- [ ] API rate limiting
- [ ] Input sanitization
- [ ] CORS configuration
- [ ] Environment variables for secrets

## 📊 Performance Optimization

### Implemented
- ✅ Gzip compression (nginx)
- ✅ Cached network images
- ✅ Optimized asset loading
- ✅ Lazy loading widgets

### Future Optimizations
- [ ] Code splitting
- [ ] Service worker caching
- [ ] CDN integration
- [ ] Image optimization
- [ ] Bundle size analysis

## 🧪 Testing Strategy

### Current State
- ⚠️ No tests implemented

### Recommended Testing
```bash
# Unit tests
flutter test

# Widget tests
flutter test test/widgets/

# Integration tests
flutter drive --target=test_driver/app.dart
```

## 📦 Deployment

### Docker Hub
```bash
docker tag pitch_sense your-username/pitch_sense:latest
docker push your-username/pitch_sense:latest
```

### Cloud Platforms

#### AWS ECS/Fargate
1. Push to ECR: `docker tag & push`
2. Create task definition
3. Deploy to Fargate cluster

#### Google Cloud Run
```bash
gcloud run deploy pitch-sense \
  --image gcr.io/your-project/pitch_sense \
  --platform managed \
  --port 80
```

#### Vercel/Netlify
- Build with `flutter build web`
- Deploy `build/web` directory

## 🐛 Known Issues

1. **Image Loading**: Placeholder icons used (no actual team logos)
2. **Data Source**: Mock data only (no real API integration)
3. **Responsive Design**: Optimized for mobile, desktop needs refinement
4. **Browser Support**: Tested on Chrome only

## 🔄 Version History

### v1.0.0 (Current)
- Initial release
- Dashboard with live match card
- Match center with timeline/stats/lineups
- Kinetic Noir design system
- Docker support
- Glass morphism effects

## 👥 Contributing

### Code Style
- Follow Flutter style guide
- Use `flutter format` before committing
- Keep widgets small and focused
- Document complex logic

### Git Workflow
```bash
# Create feature branch
git checkout -b feature/your-feature

# Make changes and commit
git add .
git commit -m "feat: your feature description"

# Push and create PR
git push origin feature/your-feature
```

## 📞 Support & Resources

### Documentation
- [Flutter Docs](https://flutter.dev/docs)
- [Material Design 3](https://m3.material.io)
- [Docker Docs](https://docs.docker.com)

### Community
- Flutter Discord
- Stack Overflow (flutter tag)
- GitHub Issues

## 📄 License

This project is part of the AiCoach football analysis system.

---

**Built with ❤️ using Flutter & Docker**
