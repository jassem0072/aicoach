@echo off
echo ========================================
echo   PITCH SENSE - Development Launcher
echo ========================================
echo.
echo Starting Backend API on port 3000...
echo Starting Flutter Web App...
echo.
echo Backend will run in a new window
echo Flutter will run in current window
echo.
echo Press Ctrl+C in each window to stop
echo ========================================
echo.

REM Start backend in new window
start "Pitch Sense API" cmd /k "cd /d C:\Users\USER\AiCoach\backend && npm run start:dev"

REM Wait 10 seconds for backend to start
timeout /t 10 /nobreak

REM Start Flutter in current window
cd /d C:\Users\USER\AiCoach\flutter_front
flutter run -d chrome
