# Pitch Sense - Football Analytics Flutter App

A high-performance football analytics application built with Flutter, featuring a brutalist design system inspired by the "Kinetic Noir" theme.

## Features

- 📊 Live Match Dashboard
- 📈 Real-time Statistics & Analytics
- 🎯 AI-Powered Player Analysis
- 📰 Intelligence News Feed
- ⚽ Match Center with Timeline
- 📱 Responsive Design (Mobile & Desktop)

## Design System

**Kinetic Noir Theme:**
- High-contrast brutalist design
- Dark-mode optimized
- Bold red primary accent (#E61919)
- Energetic yellow secondary (#F0E000)
- Archivo Narrow typography

## Getting Started

### Prerequisites

- Flutter SDK (>=3.0.0)
- Docker & Docker Compose (for containerized deployment)

### Local Development

```bash
# Install dependencies
flutter pub get

# Run on web
flutter run -d chrome

# Run on mobile
flutter run
```

### Docker Deployment

```bash
# Build and run with Docker Compose
docker-compose up --build

# Or build manually
docker build -t pitch_sense .
docker run -p 8080:80 pitch_sense
```

The app will be available at `http://localhost:8080`

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── config/
│   ├── theme.dart           # Theme configuration
│   └── colors.dart          # Color palette
├── screens/
│   ├── dashboard_screen.dart
│   ├── match_center_screen.dart
│   ├── analysis_screen.dart
│   └── news_feed_screen.dart
├── widgets/
│   ├── glass_card.dart
│   ├── stat_card.dart
│   ├── news_card.dart
│   └── bottom_nav_bar.dart
└── models/
    ├── match.dart
    ├── player.dart
    └── stat.dart
```

## Building for Production

### Web
```bash
flutter build web --release
```

### Android
```bash
flutter build apk --release
```

### iOS
```bash
flutter build ios --release
```

## Environment Variables

Create a `.env` file for configuration:

```
API_BASE_URL=https://your-api-endpoint.com
API_KEY=your_api_key_here
```

## License

This project is part of the AiCoach football analysis system.
