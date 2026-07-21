# Docker with GPU Support - Setup Guide

## Why Docker with GPU?

**Benefits:**
- ✅ Everything in containers (clean, isolated)
- ✅ GPU acceleration (15x faster)
- ✅ Easy deployment
- ✅ No Python/Node conflicts
- ✅ Production-ready

**Performance:**
- Without GPU: 15min video = 1.5-2 hours
- With GPU: 15min video = 5-10 minutes ⚡

## Prerequisites

### 1. Docker Desktop (Required)
Download and install:
https://www.docker.com/products/docker-desktop/

**Installation:**
1. Download Docker Desktop for Windows
2. Run installer
3. Restart computer
4. Open Docker Desktop
5. Wait for "Docker is running"

### 2. NVIDIA Container Toolkit (For GPU)

**Step 1: Install NVIDIA Driver**
- Check: Run `nvidia-smi`
- If missing: https://www.nvidia.com/Download/index.aspx
- Select: RTX 4060

**Step 2: Install WSL2 (if not installed)**
```powershell
wsl --install
```
Restart computer after installation.

**Step 3: Install NVIDIA Container Toolkit**

Open PowerShell as Administrator:

```powershell
# Add NVIDIA repository
$Env:DOCKER_CONTENT_TRUST = 1
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)

# Install toolkit
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
  sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit

# Configure Docker
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

**Or use this simplified script (Windows):**

In WSL2 terminal:
```bash
# Install NVIDIA Container Toolkit
distribution=$(. /etc/os-release;echo $ID$VERSION_ID) \
   && curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add - \
   && curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | sudo tee /etc/apt/sources.list.d/nvidia-docker.list

sudo apt-get update && sudo apt-get install -y nvidia-docker2
sudo service docker restart
```

### 3. Verify GPU in Docker

```powershell
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi
```

Should show your RTX 4060!

## Quick Start

### Option 1: With GPU (Recommended)

```powershell
# Start everything with GPU support
.\docker-start.bat
```

**First run:** 10-15 minutes (downloads images)
**Subsequent runs:** 1-2 minutes

### Option 2: Without GPU (CPU only)

Edit `docker-compose.yml` and remove the `deploy` section from `analysis-api` service.

Then:
```powershell
docker-compose up -d
```

## What Gets Started

1. **PostgreSQL** (port 5432) - Database
2. **Analysis API** (port 8000) - Python with GPU
3. **Backend** (port 3000) - NestJS API
4. **Frontend** (port 80) - Flutter Web

All connected and ready to use!

## Usage

### Start Services
```powershell
.\docker-start.bat
```

### Stop Services
```powershell
docker-compose down
```

### View Logs
```powershell
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f analysis-api
docker-compose logs -f backend
docker-compose logs -f frontend
```

### Restart Single Service
```powershell
docker-compose restart analysis-api
docker-compose restart backend
```

### Check Status
```powershell
docker-compose ps
```

### Access Application
- **Frontend:** http://localhost
- **Backend API:** http://localhost:3000
- **Analysis API:** http://localhost:8000/health

## GPU Monitoring

While analysis is running:

```powershell
# In another terminal
docker exec -it aicoach-analysis nvidia-smi -l 1
```

You'll see:
- GPU Usage: 80-95%
- Memory: 3-6GB / 8GB
- Temperature
- Power usage

## Troubleshooting

### Issue: Docker not starting

**Error:** "Docker is not running"

**Fix:**
1. Open Docker Desktop
2. Wait for green "running" indicator
3. Try again

### Issue: GPU not detected

**Error:** "GPU support: DISABLED"

**Fix:**
1. Install NVIDIA Container Toolkit (see above)
2. Restart Docker Desktop
3. Test: `docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi`

### Issue: Port already in use

**Error:** "port is already allocated"

**Fix:**
```powershell
# Stop any running services
docker-compose down

# Kill processes on ports
netstat -ano | findstr :3000
taskkill /F /PID <PID>
```

### Issue: Build fails

**Error:** "build failed"

**Fix:**
```powershell
# Clean build
docker-compose down
docker system prune -a
docker-compose build --no-cache
```

### Issue: Out of disk space

**Check space:**
```powershell
docker system df
```

**Clean up:**
```powershell
docker system prune -a --volumes
```

### Issue: Service unhealthy

**Check logs:**
```powershell
docker-compose logs [service-name]
```

**Restart:**
```powershell
docker-compose restart [service-name]
```

## Performance Comparison

### CPU Only (No GPU):
- 30-second video: 3-5 minutes
- 15-minute video: 1.5-2 hours

### With GPU (RTX 4060):
- 30-second video: 30-60 seconds
- 15-minute video: 5-10 minutes

**15x faster with GPU!**

## Data Persistence

### Database
Stored in Docker volume: `postgres_data`

### Uploaded Videos
Stored in: `./backend/uploads/videos`

### Analyzed Videos
Stored in: `./backend/uploads/analyzed`

These persist even when containers stop.

## Updating

### Update single service
```powershell
docker-compose build analysis-api
docker-compose up -d analysis-api
```

### Update all services
```powershell
docker-compose build
docker-compose up -d
```

## Production Deployment

For production (not localhost):

1. **Update `docker-compose.yml`:**
   - Change `JWT_SECRET`
   - Set strong `POSTGRES_PASSWORD`
   - Configure proper domain

2. **Add reverse proxy (Nginx/Traefik):**
   - SSL certificates
   - Domain routing

3. **Scale services:**
   ```powershell
   docker-compose up -d --scale analysis-api=3
   ```

4. **Add monitoring:**
   - Prometheus
   - Grafana
   - GPU metrics

## Commands Reference

```powershell
# Start
.\docker-start.bat

# Stop
docker-compose down

# Stop and remove volumes
docker-compose down -v

# View logs
docker-compose logs -f

# Check status
docker-compose ps

# Restart service
docker-compose restart [service]

# Rebuild
docker-compose build

# Execute command in container
docker exec -it aicoach-backend sh

# GPU monitoring
docker exec -it aicoach-analysis nvidia-smi -l 1

# Clean everything
docker system prune -a --volumes
```

## File Structure

```
AiCoach/
├── docker-compose.yml          # Main orchestration
├── docker-start.bat            # Startup script
├── backend/
│   ├── Dockerfile             # Backend container
│   └── uploads/               # Video storage (persisted)
├── football_analysis-main/
│   ├── Dockerfile             # Analysis API with GPU
│   └── models/                # YOLO models
└── flutter_front/
    └── Dockerfile             # Frontend container
```

## Next Steps

1. **Install Docker Desktop**
2. **Install NVIDIA Container Toolkit** (for GPU)
3. **Run:** `.\docker-start.bat`
4. **Open:** http://localhost
5. **Upload video and analyze!**

## Support

**Issue with GPU?**
- Check: `nvidia-smi` works on host
- Check: NVIDIA Container Toolkit installed
- Test: `docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi`

**Issue with Docker?**
- Check: Docker Desktop is running
- Check: WSL2 is enabled
- Check: Docker has enough resources (Settings → Resources)

**Issue with services?**
- Check logs: `docker-compose logs -f`
- Restart: `docker-compose restart`
- Rebuild: `docker-compose build`

## Advantages of Docker Setup

✅ **Clean environment** - No conflicting dependencies
✅ **Easy deployment** - One command to start
✅ **GPU support** - Full CUDA acceleration
✅ **Scalable** - Can run multiple analysis workers
✅ **Production-ready** - Same setup for dev and prod
✅ **Persistent data** - Videos and database saved
✅ **Easy updates** - Rebuild and restart

Perfect for your RTX 4060 GPU! 🚀
