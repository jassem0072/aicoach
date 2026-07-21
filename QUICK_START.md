# AI Coach - Quick Start Guide

## 🎯 Choose Your Path

### Path 1: Full System (Recommended)
**Build all services separately - most reliable**

```powershell
.\docker-build-separate.bat
```

**Time:** 17-33 minutes  
**Result:** Full application with web UI at http://localhost

---

### Path 2: Backend Only (Fastest)
**Skip Flutter frontend, test APIs directly**

```powershell
docker compose -f docker-compose.cpu.no-frontend.yml up -d
```

**Time:** 7-13 minutes  
**Result:** Backend + Analysis APIs (no web UI)

**Test it:**
```powershell
# Health check
curl http://localhost:3000
curl http://localhost:8000/health

# Register user
curl -X POST http://localhost:3000/auth/register `
  -H "Content-Type: application/json" `
  -d '{\"username\":\"test\",\"email\":\"test@test.com\",\"password\":\"test123\"}'
```

**Add frontend later:**
```powershell
docker compose -f docker-compose.cpu.yml build frontend
docker compose -f docker-compose.cpu.yml up -d frontend
```

---

### Path 3: Patient Build
**Build everything together with extended timeout**

```powershell
$env:DOCKER_CLIENT_TIMEOUT="1800"
$env:COMPOSE_HTTP_TIMEOUT="1800"
docker compose -f docker-compose.cpu.yml up -d
```

**Time:** 17-33 minutes (single build)  
**Result:** Full application

---

## 📊 Monitor Progress

```powershell
# Check build status
.\check-build-progress.ps1

# Watch logs in real-time
docker compose -f docker-compose.cpu.yml logs -f

# Watch specific service
docker compose -f docker-compose.cpu.yml logs -f analysis-api
```

---

## 🚀 After Build Completes

### Check Services

```powershell
docker compose -f docker-compose.cpu.yml ps
```

**Expected output:**
```
NAME                  STATUS          PORTS
aicoach-postgres      Up (healthy)    0.0.0.0:5432->5432/tcp
aicoach-analysis      Up (healthy)    0.0.0.0:8000->8000/tcp
aicoach-backend       Up (healthy)    0.0.0.0:3000->3000/tcp
aicoach-frontend      Up              0.0.0.0:80->80/tcp
```

### Access Your Application

- **Web App:** http://localhost
- **Backend API:** http://localhost:3000
- **Analysis API:** http://localhost:8000/health
- **Database:** localhost:5432 (postgres/postgres123)

---

## 🎮 Usage

### Upload Video

1. Open http://localhost
2. Login/Register
3. Go to "Videos" section
4. Click "Upload Video"
5. Select a football match video (.mp4)
6. Click "Analyze"

### Analysis Time (CPU-only)

- **30-second clip:** 3-5 minutes
- **5-minute video:** 15-25 minutes
- **15-minute video:** 1.5-2 hours

> 💡 **Tip:** For GPU acceleration (15x faster), see `DOCKER_SETUP_COMPLETE.md`

---

## 🛠️ Common Commands

```powershell
# Start services
docker compose -f docker-compose.cpu.yml up -d

# Stop services
docker compose -f docker-compose.cpu.yml down

# Restart a service
docker compose -f docker-compose.cpu.yml restart backend

# View logs
docker compose -f docker-compose.cpu.yml logs -f

# Check status
docker compose -f docker-compose.cpu.yml ps

# Rebuild a service
docker compose -f docker-compose.cpu.yml build backend
docker compose -f docker-compose.cpu.yml up -d backend
```

---

## 🐛 Troubleshooting

### Services won't start

```powershell
# Check logs for errors
docker compose -f docker-compose.cpu.yml logs

# Restart Docker Desktop
# System tray → Right-click Docker icon → Restart

# Try again
docker compose -f docker-compose.cpu.yml up -d
```

### Port already in use

```powershell
# Find what's using the port
netstat -ano | findstr :3000
netstat -ano | findstr :8000
netstat -ano | findstr :80

# Kill the process
taskkill /F /PID <PID>
```

### Build failed

```powershell
# Clean and rebuild
docker compose -f docker-compose.cpu.yml down
docker builder prune -a
docker compose -f docker-compose.cpu.yml build --no-cache
docker compose -f docker-compose.cpu.yml up -d
```

### Out of disk space

```powershell
# Clean unused Docker resources
docker system prune -a --volumes

# Warning: This removes ALL unused images, containers, volumes
# Make sure to save any important data first!
```

---

## 📚 Documentation

- **Full Docker Setup:** `DOCKER_SETUP_COMPLETE.md`
- **Build Timeout Solutions:** `DOCKER_BUILD_SOLUTIONS.md`
- **GPU Setup (15x faster):** `DOCKER_SETUP_COMPLETE.md` → GPU Setup section
- **Backend API:** `backend/README.md`

---

## 🎯 Recommended First Steps

1. **Start with Path 2** (Backend Only) - fastest way to verify everything works
   ```powershell
   docker compose -f docker-compose.cpu.no-frontend.yml up -d
   ```

2. **Test the APIs** with curl or Postman

3. **Add frontend** when backend works
   ```powershell
   docker compose -f docker-compose.cpu.yml build frontend
   docker compose -f docker-compose.cpu.yml up -d frontend
   ```

4. **Upload a short test video** (30 seconds) to verify analysis

5. **Setup GPU** for 15x faster analysis (optional but recommended)
   - See `DOCKER_SETUP_COMPLETE.md` → GPU Setup section

---

## ⚡ Performance Tips

### For Faster Builds

```powershell
# Enable BuildKit (faster subsequent builds)
$env:DOCKER_BUILDKIT="1"
$env:COMPOSE_DOCKER_CLI_BUILD="1"
```

### For Faster Analysis

1. **Use shorter videos** for testing (30-60 seconds)
2. **Setup GPU** - 15x faster than CPU (see `DOCKER_SETUP_COMPLETE.md`)
3. **Use extract-clips.bat** to test on clips before full video

---

## 🆘 Need Help?

### Check Prerequisites

```powershell
.\check-docker-gpu.bat
```

### Check Build Progress

```powershell
.\check-build-progress.ps1
```

### View Detailed Logs

```powershell
docker compose -f docker-compose.cpu.yml logs -f analysis-api
```

---

## 🎉 Success Checklist

- [ ] Docker Desktop is running
- [ ] Services built successfully
- [ ] All containers show "Up (healthy)"
- [ ] http://localhost loads the web app
- [ ] Can register/login
- [ ] Can upload a video
- [ ] Analysis completes successfully

---

## Next Steps

1. **Start building:** Choose a path above
2. **Test the system:** Upload a short video
3. **Setup GPU:** For production use (optional)
4. **Read documentation:** Explore other features

**Let's get started! 🚀**

```powershell
# The most reliable way to start:
.\docker-build-separate.bat
```
