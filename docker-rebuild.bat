@echo off
setlocal
set COMPOSE=docker-compose.cpu.no-frontend.yml
set LOG=%~dp0docker-rebuild-log.txt
echo AiCoach Docker Rebuild > "%LOG%"
echo Generated: %DATE% %TIME% >> "%LOG%"
echo ============================================ >> "%LOG%"

echo.
echo [1/4] Checking Docker...
docker version >> "%LOG%" 2>&1
if errorlevel 1 (
  echo   [FAIL] Docker is not running. Start Docker Desktop and retry.
  echo [FAIL] docker not available >> "%LOG%"
  type "%LOG%"
  pause
  exit /b 1
)
echo   [OK] Docker is available

echo.
echo [2/4] Stopping old containers...
docker compose -f "%~dp0%COMPOSE%" down >> "%LOG%" 2>&1

echo.
echo [3/4] Rebuilding and starting (this can take several minutes)...
docker compose -f "%~dp0%COMPOSE%" up -d --build >> "%LOG%" 2>&1
if errorlevel 1 (
  echo   [FAIL] Build/start failed - see docker-rebuild-log.txt
  echo [FAIL] compose up failed >> "%LOG%"
  type "%LOG%"
  pause
  exit /b 1
)
echo   [OK] Containers started

echo.
echo [4/4] Waiting for analysis service health...
echo. >> "%LOG%"
echo === Waiting for /health === >> "%LOG%"
set TRIES=0
:waitloop
set /a TRIES+=1
timeout /t 3 >nul
curl -s http://localhost:8000/health > "%TEMP%\aicoach_health.txt" 2>nul
findstr /C:"status" "%TEMP%\aicoach_health.txt" >nul 2>nul
if not errorlevel 1 goto healthy
if %TRIES% GEQ 20 goto giveup
goto waitloop

:healthy
echo   [OK] Analysis service is up
echo --- /health response --- >> "%LOG%"
type "%TEMP%\aicoach_health.txt" >> "%LOG%"
echo. >> "%LOG%"
goto status

:giveup
echo   [WARN] Health not confirmed after ~60s (build/model load may still be running)
echo [WARN] health not confirmed >> "%LOG%"

:status
echo. >> "%LOG%"
echo === docker compose ps === >> "%LOG%"
docker compose -f "%~dp0%COMPOSE%" ps >> "%LOG%" 2>&1

echo. >> "%LOG%"
echo === analysis container last logs === >> "%LOG%"
docker logs --tail 40 aicoach-analysis >> "%LOG%" 2>&1

echo ============================================ >> "%LOG%"
echo DONE >> "%LOG%"

echo.
echo Rebuild complete. Log written to:
echo   %LOG%
echo.
type "%LOG%"
echo.
echo Next: open http://localhost:8000/health in a browser -- it should show
echo   "torch_available": true  and  "model": ".../yolov8x.pt"
echo.
pause
