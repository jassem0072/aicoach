@echo off
echo ================================
echo Building Services Separately
echo ================================

echo.
echo Step 1/4: Building Analysis API (5-10 min)...
docker compose -f docker-compose.cpu.yml build analysis-api
if %errorlevel% neq 0 (
    echo ERROR: Analysis API build failed!
    exit /b %errorlevel%
)

echo.
echo Step 2/4: Building Backend (2-3 min)...
docker compose -f docker-compose.cpu.yml build backend
if %errorlevel% neq 0 (
    echo ERROR: Backend build failed!
    exit /b %errorlevel%
)

echo.
echo Step 3/4: Starting core services...
docker compose -f docker-compose.cpu.yml up -d postgres analysis-api backend
if %errorlevel% neq 0 (
    echo ERROR: Failed to start core services!
    exit /b %errorlevel%
)

echo.
echo Step 4/4: Building Frontend (10-15 min)...
docker compose -f docker-compose.cpu.yml build frontend
if %errorlevel% neq 0 (
    echo ERROR: Frontend build failed!
    exit /b %errorlevel%
)

echo.
echo Starting frontend...
docker compose -f docker-compose.cpu.yml up -d frontend

echo.
echo ================================
echo All services built and started!
echo ================================
echo.
echo Access your application:
echo - Frontend: http://localhost
echo - Backend:  http://localhost:3000
echo - Analysis: http://localhost:8000/health
echo.
echo Check status: docker compose -f docker-compose.cpu.yml ps
echo View logs:    docker compose -f docker-compose.cpu.yml logs -f
