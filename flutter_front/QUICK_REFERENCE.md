# Pitch Sense - Quick Reference Card

## 🚀 Build & Run (Choose One)

### Docker (Easiest)
```bash
cd flutter_front
docker-compose build && docker-compose up -d
start http://localhost:8080
```

### Flutter Dev
```bash
cd flutter_front
flutter run -d chrome
```

---

## 📂 File Locations

| What | Where |
|------|-------|
| **Screens** | `lib/screens/*.dart` |
| **Widgets** | `lib/widgets/*.dart` |
| **Colors** | `lib/config/colors.dart` |
| **Theme** | `lib/config/theme.dart` |
| **Entry** | `lib/main.dart` |

---

## 🎨 Key Colors

```dart
Primary Red:    #E61919  (highlights, live)
Light Red:      #FFB4AA  (hover, active)
Yellow:         #F6E611  (stats, actions)
Background:     #131313  (dark theme)
Glass Border:   rgba(255,255,255,0.1)
```

---

## 📱 5 Screens Overview

| # | Name | File | Status |
|---|------|------|--------|
| 0 | Dashboard | `dashboard_screen.dart` | ✅ Enhanced |
| 1 | Analysis | `analysis_screen.dart` | ✅ NEW |
| 2 | Match | `match_center_screen.dart` | ✅ Done |
| 3 | Coach | `coach_screen.dart` | ✅ NEW |
| 4 | News | `news_screen.dart` | ✅ NEW |

---

## 🔧 Common Commands

```bash
# Analyze code
flutter analyze

# Format code
flutter format lib/

# Clean build
flutter clean

# Get dependencies
flutter pub get

# Build for web
flutter build web --release

# Docker logs
docker-compose logs -f

# Stop Docker
docker-compose down
```

---

## 🎯 Key Features by Screen

### Dashboard
- Live match tracking
- AI player insights
- Quick stats grid
- News feed

### Analysis
- Video player with AI overlays
- 4 performance metrics
- Movement heatmap
- AI recommendations
- Performance trend

### Coach
- Formation board (4-3-3)
- AI drill suggestions
- Training schedule
- Fitness overview

### News
- Category filters
- Featured story
- News articles
- Live scores ticker

---

## 📊 File Sizes

```
analysis_screen.dart    26.7 KB  ← Biggest (animations + painting)
coach_screen.dart       19.9 KB  ← Custom painters
news_screen.dart        16.3 KB  ← State management
dashboard_screen.dart    9.8 KB  ← Simplified
```

---

## 🔄 Update Workflow

1. Edit `.dart` files
2. Save (hot reload if `flutter run`)
3. Test in browser
4. Rebuild Docker if needed:
   ```bash
   docker-compose down
   docker-compose build
   docker-compose up -d
   ```

---

## 🐛 Troubleshooting

| Problem | Solution |
|---------|----------|
| Port 8080 in use | `docker-compose down` or change port |
| Images not loading | Check internet, wait for spinner |
| Flutter not found | Install Flutter SDK, add to PATH |
| Build errors | `flutter clean && flutter pub get` |
| Layout overflow | Increase window size, zoom out |

---

## 🎨 Design Patterns

```
Glass Card:
• Background: rgba(255,255,255,0.05)
• Border: rgba(255,255,255,0.1)
• Blur: 20px
• Hover: Glow effect

Buttons:
• Primary: Yellow background
• Secondary: Outline only
• Labels: UPPERCASE

Typography:
• Font: Archivo Narrow
• Labels: 12px, 700 weight
• Headlines: 24-32px, 700 weight
• Body: 16px, 400 weight
```

---

## 📦 Dependencies

```yaml
# pubspec.yaml
dependencies:
  flutter:
    sdk: flutter
  # All needed dependencies already included
```

---

## 🌐 Network Images

All from Unsplash:
- Analysis: Action shot
- Dashboard: 3 news cards
- News: Featured + 3 articles

Error handling:
- Loading spinner while fetching
- Fallback icon on error
- Browser caching automatic

---

## 🎭 Animations

| Where | What | Duration |
|-------|------|----------|
| Analysis | Scanline | 3s loop |
| All Cards | Hover glow | 300ms |
| News Cards | Image zoom | 500ms |
| Navigation | Page slide | 300ms |

---

## 📐 Layouts

```
Mobile (< 768px):
• 1 column
• Stacked cards
• Horizontal scrolling

Desktop (≥ 768px):
• 2-4 columns
• Grid layouts
• More content visible
```

---

## ✅ Pre-Launch Checklist

- [ ] Run `flutter analyze` (0 errors)
- [ ] Test all 5 screens
- [ ] Verify navigation works
- [ ] Check images load
- [ ] Test animations
- [ ] Verify responsive layout
- [ ] Check console for errors (F12)
- [ ] Test on Chrome, Edge
- [ ] Docker build succeeds
- [ ] Port 8080 accessible

---

## 📞 Quick Help

**Flutter Doctor:**
```bash
flutter doctor
```

**Check Devices:**
```bash
flutter devices
```

**Clear Cache:**
```bash
flutter clean
```

**Update Flutter:**
```bash
flutter upgrade
```

---

## 🎯 Key Code Snippets

### Custom Painting
```dart
CustomPaint(
  painter: _PitchPainter(),
  child: Stack(...),
)
```

### Network Image
```dart
Image.network(
  'https://url.com/image.jpg',
  loadingBuilder: (context, child, progress) {
    if (progress == null) return child;
    return CircularProgressIndicator();
  },
  errorBuilder: (context, error, stackTrace) {
    return Icon(Icons.error);
  },
)
```

### Glass Card
```dart
GlassCard(
  leftBorder: BorderSide(
    color: KineticNoirColors.primaryContainer,
    width: 4,
  ),
  child: Column(...),
)
```

---

## 🚀 Deployment Options

1. **Firebase Hosting**: `firebase deploy`
2. **Netlify**: Upload `build/web/`
3. **GitHub Pages**: Push to gh-pages
4. **Docker**: `docker-compose up -d`
5. **Custom Server**: Copy `build/web/` to nginx

---

## 📏 Project Stats

- **Total Screens**: 5
- **New Screens**: 3
- **Widgets**: 7
- **Lines of Code**: ~2,500
- **Custom Painters**: 2
- **Animations**: 5+
- **Network Images**: 10+

---

## 🎬 Demo Flow

1. Open http://localhost:8080
2. Click **Hub** → See dashboard
3. Click **Analysis** → Watch scanline animate
4. Click **Match** → See match timeline
5. Click **Coach** → View formation board
6. Click **News** → Filter categories

---

## 💡 Pro Tips

- Use hot reload (r key) for fast iteration
- Check DevTools (F12) for errors
- Test mobile view (DevTools device mode)
- Use `const` constructors for performance
- Clear cache if issues persist
- Zoom browser to fit content

---

## 📚 Documentation Files

1. `IMPLEMENTATION_COMPLETE.md` - Full guide
2. `SCREEN_FEATURES.md` - Feature breakdown
3. `BUILD_AND_RUN.md` - Deployment
4. `APP_STRUCTURE.md` - Architecture
5. `QUICK_REFERENCE.md` - This file

---

**Status**: ✅ COMPLETE & READY TO DEPLOY

**Build**: `docker-compose build`

**Run**: `docker-compose up -d`

**Access**: http://localhost:8080

---

_All screens fully implemented. Docker ready. Let's go! 🚀⚽_
