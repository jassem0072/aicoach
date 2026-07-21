# Docker Build Timeout Solutions

## The Problem

The Flutter frontend build is taking 10-20 minutes, which is **NORMAL** for Flutter web builds. This causes Docker Compose to timeout when building all services together.

## Why Flutter Builds Are Slow

1. **Flutter SDK Download**: ~500MB download on first build
2. **Dependency Resolution**: Pub.dev package downloads
3. **Web Compilation**: Dart → JavaScript compilation is CPU-intensive
4. **Multi-stage Build**: Build stage + nginx stage

**Expected times:**
- Analysis API: 5-10 minutes (Python + PyTorch + YOLO)
- Backend: 2-3 minutes (Node.js)
- Frontend: 10-20 minutes (Flutter web)
- **Total: 17-33 minutes**

---

## ✅ SOLUTION 1: Build Services Separately (RECOMMENDED)

This is the most reliable approach. Build each service individually so timeouts don't affect the entire process.

### Quick Command

```powershell
.\docker-build-separate.bat
```

This script will:
1. Build Analysis API (5-10 min)
2. Build Backend (2-3 min)
3. Start core services
4. Build Frontend (10-15 min)
5. Start frontend

**Advantages:**
- ✅ No timeout issues
- ✅ See progress for each service
- ✅ If one fails, others are already built
- ✅ Can start using backend/analysis while frontend builds

---

## ✅ SOLUTION 2: Skip Frontend for Now

Test the backend and analysis API without waiting for the Flutter build.

### Quick Command

```powershell
docker compose -f docker-compose.cpu.no-frontend.yml up -d
```

**What you get:**
- ✅ Backend API: http://localhost:3000
- ✅ Analysis API: http://localhost:8000/health
- ✅ PostgreSQL database
- ⚠️ No web UI (use Postman/curl to test APIs)

**Build takes:** 7-13 minutes (without frontend)

### Test Backend Manually

```powershell
# Check backend health
curl http://localhost:3000

# Test analysis API
curl http://localhost:8000/health

# Register a user
curl -X POST http://localhost:3000/auth/register `
  -H "Content-Type: application/json" `
  -d '{\"username\":\"test\",\"email\":\"test@test.com\",\"password\":\"test123\"}'

# Login
curl -X POST http://localhost:3000/auth/login `
  -H "Content-Type: application/json" `
  -d '{\"email\":\"test@test.com\",\"password\":\"test123\"}'
```

### Add Frontend Later

Once core services work, build and add frontend:

```powershell
# Build frontend
docker compose -f docker-compose.cpu.yml build frontend

# Start frontend only
docker compose -f docker-compose.cpu.yml up -d frontend
```

---

## ✅ SOLUTION 3: Build with Extended Timeout

Increase Docker Compose timeout to 30 minutes.

### PowerShell Commands

```powershell
# Set timeout to 30 minutes (1800 seconds)
$env:DOCKER_CLIENT_TIMEOUT="1800"
$env:COMPOSE_HTTP_TIMEOUT="1800"

# Build everything
docker compose -f docker-compose.cpu.yml build

# Start services
docker compose -f docker-compose.cpu.yml up -d
```

**Note:** This will still take 17-33 minutes total, but won't timeout.

---

## ✅ SOLUTION 4: Use BuildKit with Better Caching

Enable Docker BuildKit for faster subsequent builds.

### PowerShell Commands

```powershell
# Enable BuildKit
$env:DOCKER_BUILDKIT="1"
$env:COMPOSE_DOCKER_CLI_BUILD="1"

# Build with better caching
docker compose -f docker-compose.cpu.yml build --progress=plain

# Start services
docker compose -f docker-compose.cpu.yml up -d
```

**Advantages:**
- ✅ First build: Same time (17-33 min)
- ✅ Subsequent builds: **Much faster** (2-5 min) due to layer caching
- ✅ Better build output visibility

---

## ✅ SOLUTION 5: Pre-build Images Individually

Build images with more control and monitoring.

```powershell
# Build Analysis API with output
docker build -f ./football_analysis-main/Dockerfile.cpu -t aicoach-analysis:latest ./football_analysis-main

# Build Backend
docker build -f ./backend/Dockerfile -t aicoach-backend:latest ./backend

# Build Frontend (this is the slow one)
docker build -f ./flutter_front/Dockerfile -t aicoach-frontend:latest ./flutter_front

# Use docker compose with pre-built images
docker compose -f docker-compose.cpu.yml up -d
```

---

## 🎯 RECOMMENDED WORKFLOW

### For First Time Setup:

**Option A: Build separately (fastest to get working)**
```powershell
.\docker-build-separate.bat
```

**Option B: Test backend first (frontend later)**
```powershell
# Start core services only
docker compose -f docker-compose.cpu.no-frontend.yml up -d

# Test APIs...

# Add frontend when ready
docker compose -f docker-compose.cpu.yml build frontend
docker compose -f docker-compose.cpu.yml up -d frontend
```

### For Subsequent Builds:

```powershell
# Enable BuildKit for faster rebuilds
$env:DOCKER_BUILDKIT="1"
$env:COMPOSE_DOCKER_CLI_BUILD="1"

# Rebuild only changed services
docker compose -f docker-compose.cpu.yml build --no-cache frontend
docker compose -f docker-compose.cpu.yml up -d
```

---

## Monitoring Build Progress

### Watch Build Output

```powershell
# Build with visible output
docker compose -f docker-compose.cpu.yml build --progress=plain
```

### Check Docker Desktop

1. Open Docker Desktop
2. Go to "Images" tab
3. Watch build progress in real-time

### Monitor System Resources

```powershell
# Watch CPU/Memory in Task Manager
# Ctrl+Shift+Esc → Performance tab

# Or use PowerShell
Get-Counter '\Processor(_Total)\% Processor Time' -Continuous
```

---

## Optimizing Flutter Build Time

### Option 1: Use Smaller Base Image

Currently using `ghcr.io/cirruslabs/flutter:stable` (~3GB)

Could use lighter image, but may have compatibility issues.

### Option 2: Multi-stage with Caching

The current Dockerfile already uses multi-stage builds (build + nginx), which is optimal.

### Option 3: Pre-download Dependencies

Create a cached layer for Flutter dependencies:

```dockerfile
# Add this to Dockerfile after pub get
RUN flutter precache --web
```

This pre-caches web-specific Flutter artifacts.

---

## Troubleshooting

### Build Stuck at "Resolving dependencies..."

**This is normal.** Flutter pub get can take 3-5 minutes. Be patient.

### Build Stuck at "Running Gradle task..."

If you see this, it means Flutter is trying to build for Android instead of web. Check Dockerfile.

### Build Fails with "Out of Memory"

Increase Docker memory:
1. Docker Desktop → Settings → Resources
2. Memory: Set to at least **8GB**
3. Apply & Restart

### Build Fails with Network Error

```powershell
# Retry the build
docker compose -f docker-compose.cpu.yml build --no-cache
```

### Previous Build is Stuck

```powershell
# Stop everything
docker compose -f docker-compose.cpu.yml down

# Remove old containers
docker ps -a -q | ForEach-Object { docker rm $_ }

# Clean build cache (optional, will make next build slower)
docker builder prune -a
```

---

## Build Time Expectations

### First Build (No Cache):

| Service | Time | What's Happening |
|---------|------|------------------|
| postgres | 10s | Just pulling image |
| analysis-api | 5-10 min | PyTorch + YOLO models |
| backend | 2-3 min | npm install |
| frontend | 10-20 min | Flutter SDK + pub get + build |
| **TOTAL** | **17-33 min** | All services |

### Subsequent Builds (With Cache):

| Service | Time | What's Cached |
|---------|------|---------------|
| postgres | 5s | Already pulled |
| analysis-api | 1-2 min | Python packages cached |
| backend | 30s | node_modules cached |
| frontend | 2-5 min | Flutter SDK + deps cached |
| **TOTAL** | **4-9 min** | Much faster |

---

## Quick Reference Commands

```powershell
# RECOMMENDED: Build separately
.\docker-build-separate.bat

# Alternative: Skip frontend for now
docker compose -f docker-compose.cpu.no-frontend.yml up -d

# With extended timeout
$env:DOCKER_CLIENT_TIMEOUT="1800"
$env:COMPOSE_HTTP_TIMEOUT="1800"
docker compose -f docker-compose.cpu.yml up -d

# With BuildKit (faster subsequent builds)
$env:DOCKER_BUILDKIT="1"
$env:COMPOSE_DOCKER_CLI_BUILD="1"
docker compose -f docker-compose.cpu.yml build

# Check build progress
docker compose -f docker-compose.cpu.yml build --progress=plain

# Stop everything
docker compose -f docker-compose.cpu.yml down

# Clean slate (removes all builds)
docker compose -f docker-compose.cpu.yml down
docker builder prune -a
docker volume prune
```

---

## Summary

**The timeout is not a bug** - Flutter web builds genuinely take 10-20 minutes.

**Best approach:**
1. Use `.\docker-build-separate.bat` to build services one at a time
2. Or use `docker-compose.cpu.no-frontend.yml` to skip frontend initially
3. Enable BuildKit for faster subsequent builds

**First build:** 17-33 minutes (unavoidable)  
**Subsequent builds:** 4-9 minutes (with caching)

---

## What's Next?

Choose your path:

**Path A: Build Everything (Recommended)**
```powershell
.\docker-build-separate.bat
```

**Path B: Backend First, Frontend Later**
```powershell
docker compose -f docker-compose.cpu.no-frontend.yml up -d
```

**Path C: Patient Build (Extended Timeout)**
```powershell
$env:DOCKER_CLIENT_TIMEOUT="1800"
$env:COMPOSE_HTTP_TIMEOUT="1800"
docker compose -f docker-compose.cpu.yml up -d
```

After successful build, access your app at **http://localhost** 🚀
