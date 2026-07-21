# Build & Run Guide - Pitch Sense

## ⚡ Quick Start (Docker - Recommended)

```bash
# Navigate to project
cd flutter_front

# Build and start container
docker-compose build
docker-compose up -d

# Open in browser
start http://localhost:8080
```

That's it! The app is now running at http://localhost:8080

---

## 🔧 Development Mode (Flutter)

### Prerequisites
- Flutter SDK installed
- Chrome browser

### Run Locally
```bash
cd flutter_front

# Get dependencies
flutter pub get

# Run on Chrome
flutter run -d chrome
```

The app will open automatically in Chrome with hot reload enabled.

---

## 🐳 Docker Commands

### Build Image
```bash
docker-compose build
```

### Start Container
```bash
docker-compose up -d
```

### View Logs
```bash
docker-compose logs -f
```

### Stop Container
```bash
docker-compose down
```

### Rebuild After Code Changes
```bash
docker-compose down
docker-compose build
docker-compose up -d
```

---

## 🏗️ Build for Production

### Web Build
```bash
cd flutter_front

# Create production build
flutter build web --release

# Output is in: build/web/
```

### Verify Build
```bash
# Serve locally to test
cd build/web
python -m http.server 8000

# Open http://localhost:8000
```

---

## 🔍 Troubleshooting

### Flutter Not Found
```bash
# Check Flutter installation
flutter --version

# If not installed, download from:
# https://flutter.dev/docs/get-started/install
```

### Docker Not Running
```bash
# Start Docker Desktop (Windows)
# Or check Docker service status

docker --version
```

### Port Already in Use
```bash
# Stop existing container
docker-compose down

# Or change port in docker-compose.yml:
# ports:
#   - "8081:80"  # Change 8080 to 8081
```

### Images Not Loading
- Check internet connection
- Wait for image loading spinners
- Images are from Unsplash - may be blocked by firewall

### Build Errors
```bash
# Clean Flutter cache
flutter clean

# Get dependencies
flutter pub get

# Try build again
flutter build web
```

---

## 📱 Run on Different Platforms

### Chrome (Web)
```bash
flutter run -d chrome
```

### Edge (Web)
```bash
flutter run -d edge
```

### Android Device
```bash
# Connect device via USB
flutter devices

flutter run -d <device-id>
```

### iOS Simulator (Mac only)
```bash
flutter run -d iphone
```

---

## 🧪 Testing

### Analyze Code
```bash
flutter analyze
```

### Format Code
```bash
flutter format lib/
```

### Check for Updates
```bash
flutter upgrade
```

---

## 🚀 Deployment Options

### 1. Firebase Hosting
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Initialize
firebase init hosting

# Deploy
flutter build web --release
firebase deploy
```

### 2. GitHub Pages
```bash
flutter build web --release --base-href "/repo-name/"

# Push build/web/ to gh-pages branch
```

### 3. Netlify
```bash
# Build
flutter build web --release

# Upload build/web/ folder to Netlify
# Or connect GitHub repo
```

### 4. Custom Server (nginx)
```bash
# Build
flutter build web --release

# Copy to server
scp -r build/web/* user@server:/var/www/html/

# Or use Docker image
docker build -t pitch-sense .
docker run -p 80:80 pitch-sense
```

---

## 📊 Performance Tips

### Optimize Build
```bash
# Use release mode
flutter build web --release

# Enable web renderer auto-select
flutter build web --web-renderer auto

# Or force canvas renderer for better performance
flutter build web --web-renderer canvaskit
```

### Reduce Image Size
- Images load from Unsplash (optimized)
- Use `?w=800` parameter for smaller sizes
- Already implemented in code

### Enable Caching
- Images are cached by browser automatically
- Service worker can be added for offline support

---

## 🎨 Customization

### Change Colors
Edit `lib/config/colors.dart`:
```dart
static const Color primaryContainer = Color(0xFFE61919); // Red
static const Color secondaryFixed = Color(0xFFF6E611); // Yellow
```

### Change Theme
Edit `lib/config/theme.dart`:
```dart
fontFamily: 'Archivo Narrow',
fontSize: 16,
```

### Change Images
Edit screen files:
```dart
Image.network('https://your-image-url.com/image.jpg')
```

---

## 📦 Project Structure

```
flutter_front/
├── lib/
│   ├── main.dart              # Entry point
│   ├── config/                # Colors, theme
│   ├── screens/               # All 5 screens
│   ├── widgets/               # Reusable components
│   └── models/                # Data models
├── web/
│   ├── index.html            # Web entry
│   └── manifest.json         # PWA config
├── Dockerfile                # Docker config
├── docker-compose.yml        # Docker orchestration
├── nginx.conf                # Web server config
└── pubspec.yaml             # Flutter dependencies
```

---

## 🆘 Common Issues

### "Flutter command not found"
- Install Flutter SDK
- Add to PATH
- Restart terminal

### "Chrome not found"
- Install Chrome browser
- Or use Edge: `flutter run -d edge`

### "Port 8080 already in use"
- Stop other containers: `docker ps`
- Change port in docker-compose.yml

### "Images not loading"
- Check internet connection
- Try different network
- Check firewall/proxy settings

### "Layout overflow errors"
- Screen too small
- Zoom out in browser (Ctrl + -)
- Or increase window size

---

## 📞 Support

### Documentation
- Flutter: https://flutter.dev/docs
- Docker: https://docs.docker.com
- Nginx: https://nginx.org/en/docs

### Useful Commands
```bash
# Flutter doctor - check setup
flutter doctor

# List connected devices
flutter devices

# Clear cache
flutter clean

# Update Flutter
flutter upgrade

# Docker cleanup
docker system prune -a
```

---

## ✅ Verification Steps

After building, verify:

1. **Navigation Works**
   - Click all 5 bottom nav icons
   - Each screen loads without errors

2. **Images Load**
   - Dashboard news cards show images
   - News screen shows featured story image
   - Fallback icons appear on error

3. **Animations Run**
   - Analysis screen scanline moves
   - Cards glow on hover
   - Smooth transitions

4. **Interactive Elements**
   - Category chips toggle (News)
   - Play button changes icon (Analysis)
   - Drill buttons clickable (Coach)

5. **Responsive Layout**
   - Resize browser window
   - Check mobile view (DevTools)
   - Bottom nav always visible

---

## 🎯 Production Checklist

Before deploying:

- [ ] Run `flutter analyze` - no errors
- [ ] Test on Chrome, Edge, Safari
- [ ] Test on mobile viewport
- [ ] Verify all images load
- [ ] Check animations performance
- [ ] Test all navigation
- [ ] Verify bottom nav on all screens
- [ ] Check console for errors (F12)
- [ ] Test on slow network (DevTools throttling)
- [ ] Verify Docker build works

---

## 🔄 Update Workflow

When making code changes:

1. **Edit files** in `lib/`
2. **Hot reload** (r key) if using `flutter run`
3. **Test** in browser
4. **Build Docker** if changes complete
5. **Restart container**

```bash
# Quick rebuild
docker-compose restart

# Full rebuild after code changes
docker-compose down
docker-compose build
docker-compose up -d
```

---

Your Pitch Sense app is ready to go! 🚀⚽
