@echo off
cls
echo.
echo ================================================
echo   PITCH SENSE - QUICK NAVIGATION TEST
echo ================================================
echo.
echo Starting tests...
echo.

REM Test 1: Check if app_shell has IndexedStack
echo [TEST 1] Checking navigation architecture...
findstr /C:"IndexedStack" lib\screens\app_shell.dart >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo [PASS] IndexedStack found - Navigation OK
) else (
    echo [FAIL] IndexedStack NOT found - Navigation BROKEN!
    goto :error
)
echo.

REM Test 2: Check if all screen files exist
echo [TEST 2] Checking screen files...
set MISSING=0
if not exist lib\screens\dashboard_screen.dart set MISSING=1
if not exist lib\screens\analysis_screen.dart set MISSING=1
if not exist lib\screens\match_center_screen.dart set MISSING=1
if not exist lib\screens\coach_screen.dart set MISSING=1
if not exist lib\screens\news_screen.dart set MISSING=1

if %MISSING% EQU 0 (
    echo [PASS] All 5 screen files exist
) else (
    echo [FAIL] Some screen files missing!
    goto :error
)
echo.

REM Test 3: Check Docker
echo [TEST 3] Checking Docker container...
docker ps 2>nul | findstr "pitch_sense_app" >nul
if %ERRORLEVEL% EQU 0 (
    echo [PASS] Docker container is running
    set DOCKER_OK=1
) else (
    echo [WARN] Docker container not running
    echo        Run: docker-compose up -d
    set DOCKER_OK=0
)
echo.

REM Test 4: Try to reach server
if %DOCKER_OK% EQU 1 (
    echo [TEST 4] Checking server response...
    curl -s -o nul -w "%%{http_code}" http://localhost:8080 2>nul | findstr "200" >nul
    if %ERRORLEVEL% EQU 0 (
        echo [PASS] Server is responding
    ) else (
        echo [WARN] Server not responding properly
    )
) else (
    echo [TEST 4] Skipped (Docker not running)
)
echo.

echo ================================================
echo   TEST RESULTS SUMMARY
echo ================================================
echo.
echo Code Structure:    [OK]
echo Screen Files:      [OK]
if %DOCKER_OK% EQU 1 (
    echo Docker Status:     [RUNNING]
    echo Server Status:     [CHECK MANUALLY]
) else (
    echo Docker Status:     [NOT RUNNING]
    echo Server Status:     [N/A]
)
echo.
echo ================================================
echo   MANUAL TEST REQUIRED
echo ================================================
echo.
echo 1. Open: http://localhost:8080
echo 2. Press F12 (DevTools)
echo 3. Click each bottom nav icon:
echo    - Hub (should show dashboard)
echo    - Analysis (should show video player)
echo    - Match (should show timeline)
echo    - Coach (should show formation)
echo    - News (should show filters)
echo.
echo 4. Check Console tab for RED errors
echo.
if %DOCKER_OK% EQU 1 (
    echo Opening browser...
    timeout /t 2 /nobreak >nul
    start http://localhost:8080
    echo.
    echo Opening test dashboard...
    start TEST_NAVIGATION.html
) else (
    echo Docker not running. Start with:
    echo    docker-compose up -d
)
echo.
echo ================================================
pause
goto :end

:error
echo.
echo ================================================
echo   CRITICAL ERROR DETECTED
echo ================================================
echo.
echo Please run full diagnostic:
echo    diagnose_navigation.bat
echo.
pause
exit /b 1

:end
