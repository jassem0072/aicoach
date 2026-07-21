@echo off
echo ========================================
echo PITCH SENSE - Navigation Test Script
echo ========================================
echo.

echo [1/6] Stopping any running containers...
docker-compose down
echo.

echo [2/6] Cleaning Flutter build cache...
call flutter clean
echo.

echo [3/6] Getting Flutter dependencies...
call flutter pub get
echo.

echo [4/6] Analyzing code for errors...
call flutter analyze
if %ERRORLEVEL% GEQ 2 (
    echo ERROR: Flutter analyze found critical errors!
    pause
    exit /b 1
)
echo.

echo [5/6] Building Docker image...
docker-compose build
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Docker build failed!
    pause
    exit /b 1
)
echo.

echo [6/6] Starting Docker container...
docker-compose up -d
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Docker start failed!
    pause
    exit /b 1
)
echo.

echo ========================================
echo BUILD COMPLETE!
echo ========================================
echo.
echo App is running at: http://localhost:8080
echo.
echo Testing navigation...
timeout /t 3 /nobreak >nul
echo.

REM Check if container is running
docker ps | findstr "pitch_sense_app" >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] Docker container is running
) else (
    echo [ERROR] Docker container is not running!
    docker ps -a
    pause
    exit /b 1
)
echo.

echo Opening browser...
start http://localhost:8080
echo.

echo ========================================
echo NAVIGATION TEST CHECKLIST:
echo ========================================
echo.
echo [ ] 1. Dashboard (Hub) loads first
echo [ ] 2. Click Analysis - shows video player
echo [ ] 3. Click Match - shows match timeline
echo [ ] 4. Click Coach - shows formation board
echo [ ] 5. Click News - shows category filters
echo [ ] 6. Click Hub again - back to dashboard
echo.
echo All tabs should switch INSTANTLY with no errors
echo.
echo ========================================
echo DEBUGGING INFO:
echo ========================================
echo.
echo View logs with: docker-compose logs -f
echo Stop with: docker-compose down
echo.
echo If navigation doesn't work:
echo 1. Open browser DevTools (F12)
echo 2. Check Console for errors
echo 3. Look for red errors in Console tab
echo 4. Press Ctrl+Shift+R to hard refresh
echo.
pause
