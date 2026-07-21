@echo off
echo ============================================
echo    AiCoach - Start All Services
echo ============================================
echo.

:: Start Python Analysis API
echo [1/3] Starting Python Football Analysis API...
start "Analysis API" cmd /k "cd /d %~dp0football_analysis-main && py analysis_api.py"
timeout /t 3 >nul

:: Start NestJS Backend
echo [2/3] Starting NestJS Backend...
start "Backend API" cmd /k "cd /d %~dp0backend && npm run start:dev"
timeout /t 5 >nul

:: Start Flutter Web
echo [3/3] Starting Flutter Web App...
start "Flutter Web" cmd /k "cd /d %~dp0flutter_front && flutter run -d chrome"

echo.
echo ============================================
echo  All services starting!
echo  - Analysis API: http://localhost:8000
echo  - Backend API:  http://localhost:3000
echo  - Flutter Web:  http://localhost (auto-opens)
echo ============================================
echo.
pause
