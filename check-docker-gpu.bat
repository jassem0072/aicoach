@echo off
echo.
echo ========================================
echo   DOCKER GPU PREREQUISITES CHECK
echo ========================================
echo.

echo Step 1: Checking Docker Desktop...
echo.
docker version >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Docker is not running!
    echo.
    echo Please install Docker Desktop from:
    echo https://www.docker.com/products/docker-desktop/
    echo.
    pause
    exit /b 1
)

echo [OK] Docker is installed and running
echo.
docker version | findstr "OS/Arch"
echo.

echo Step 2: Checking WSL2 Backend...
echo.
docker info | findstr "OSType: linux" >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo [OK] Docker is using WSL2 backend
) else (
    echo [WARNING] Docker might not be using WSL2 backend
    echo.
    echo To enable WSL2:
    echo 1. Open Docker Desktop
    echo 2. Go to Settings ^> General
    echo 3. Check "Use the WSL 2 based engine"
    echo 4. Click "Apply & Restart"
    echo.
)

echo.
echo Step 3: Testing GPU passthrough in Docker...
echo This will download a small test image (~100MB)
echo.
echo Running: docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi
echo.

docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi 2>temp_error.txt
set GPU_TEST_RESULT=%ERRORLEVEL%

if %GPU_TEST_RESULT% EQU 0 (
    echo.
    echo ========================================
    echo   SUCCESS! GPU PASSTHROUGH WORKS!
    echo ========================================
    echo.
    echo Your RTX 4060 is accessible from Docker containers.
    echo You can now run: docker-start.bat
    echo.
) else (
    echo.
    echo ========================================
    echo   GPU PASSTHROUGH NOT WORKING
    echo ========================================
    echo.
    type temp_error.txt
    echo.
    echo Common errors and solutions:
    echo.
    echo ERROR: "could not select device driver"
    echo FIX: Install NVIDIA Container Toolkit in WSL2
    echo      See: DOCKER_GPU_SETUP.md
    echo.
    echo ERROR: "unknown runtime"
    echo FIX: NVIDIA Docker runtime not configured
    echo      See: DOCKER_GPU_SETUP.md
    echo.
    echo ERROR: "no NVIDIA GPU"
    echo FIX: GPU not passed through to WSL2
    echo      Restart Docker Desktop
    echo.
    echo Would you like to:
    echo 1. Continue WITHOUT GPU (CPU only, slower)
    echo 2. Setup GPU support (follow DOCKER_GPU_SETUP.md)
    echo.
)

del temp_error.txt 2>nul

echo.
echo Step 4: Checking Docker Compose version...
echo.
docker compose version >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo [OK] Docker Compose (new) is available
    docker compose version
    set COMPOSE_CMD=docker compose
) else (
    docker-compose version >nul 2>&1
    if %ERRORLEVEL% EQU 0 (
        echo [WARNING] Using older docker-compose (hyphenated)
        docker-compose version
        echo.
        echo Note: GPU syntax in docker-compose.yml may need adjustment
        echo Recommend updating to newer "docker compose" (no hyphen)
        set COMPOSE_CMD=docker-compose
    ) else (
        echo [ERROR] Docker Compose not found
        pause
        exit /b 1
    )
)

echo.
echo ========================================
echo   SUMMARY
echo ========================================
echo.
if %GPU_TEST_RESULT% EQU 0 (
    echo Status: READY FOR GPU ACCELERATION
    echo.
    echo Your setup:
    echo - Docker Desktop: RUNNING
    echo - WSL2 Backend: ENABLED
    echo - GPU Passthrough: WORKING
    echo - Compose: AVAILABLE
    echo.
    echo Next step: Run docker-start.bat
    echo.
    echo Expected performance with GPU:
    echo - 15-minute video: 5-10 minutes
    echo - 30-second clip: 30-60 seconds
    echo.
) else (
    echo Status: GPU NOT AVAILABLE (will use CPU)
    echo.
    echo Your setup:
    echo - Docker Desktop: RUNNING
    echo - GPU Passthrough: NOT WORKING
    echo.
    echo You can either:
    echo 1. Run without GPU (slower but works)
    echo    - Edit docker-compose.yml
    echo    - Remove "deploy:" section from analysis-api
    echo    - Run: docker compose up -d
    echo.
    echo 2. Setup GPU support (recommended)
    echo    - Read: DOCKER_GPU_SETUP.md
    echo    - Install NVIDIA Container Toolkit in WSL2
    echo    - Test again with this script
    echo.
    echo Expected performance without GPU:
    echo - 15-minute video: 1.5-2 hours
    echo - 30-second clip: 3-5 minutes
    echo.
)

pause
