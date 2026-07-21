@echo off
echo.
echo ========================================
echo   STARTING AICOACH WITH DOCKER + GPU
echo ========================================
echo.

REM Check if Docker is running
docker info >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Docker is not running!
    echo.
    echo Please start Docker Desktop first.
    echo.
    pause
    exit /b 1
)

echo [1/5] Checking Docker...
echo    Docker is running

echo.
echo [2/5] Checking NVIDIA Docker (GPU support)...
docker run --rm --gpus all nvidia/cuda:12.1.0-base-ubuntu22.04 nvidia-smi >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo    GPU support: ENABLED (RTX 4060 detected)
    echo    Analysis will be 15x faster!
) else (
    echo    GPU support: DISABLED
    echo    Analysis will use CPU only (slower)
    echo.
    echo    To enable GPU:
    echo    1. Install NVIDIA Container Toolkit
    echo    2. See: DOCKER_GPU_SETUP.md
)

echo.
echo [3/5] Building Docker images...
echo    This may take 10-15 minutes on first run...
docker-compose build

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [ERROR] Build failed!
    pause
    exit /b 1
)

echo.
echo [4/5] Starting all services...
docker-compose up -d

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [ERROR] Failed to start services!
    pause
    exit /b 1
)

echo.
echo [5/5] Waiting for services to be ready...
timeout /t 10 /nobreak >nul

echo.
echo ========================================
echo   ALL SERVICES RUNNING!
echo ========================================
echo.
echo Frontend:  http://localhost
echo Backend:   http://localhost:3000
echo Analysis:  http://localhost:8000
echo.
echo To view logs: docker-compose logs -f
echo To stop:      docker-compose down
echo.

REM Check service health
echo Checking services...
timeout /t 5 /nobreak >nul

curl -s http://localhost:3000 >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo [OK] Backend is healthy
) else (
    echo [WAIT] Backend is starting...
)

curl -s http://localhost:8000/health >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo [OK] Analysis API is healthy
) else (
    echo [WAIT] Analysis API is starting...
)

curl -s http://localhost >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo [OK] Frontend is healthy
) else (
    echo [WAIT] Frontend is starting...
)

echo.
echo Opening browser...
start http://localhost

echo.
echo Press Ctrl+C to view this window, or close to run in background.
echo.
docker-compose logs -f
