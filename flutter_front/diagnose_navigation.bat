@echo off
echo ========================================
echo NAVIGATION DIAGNOSTIC SCRIPT
echo ========================================
echo.

echo [CHECK 1] Verifying app_shell.dart...
findstr /C:"IndexedStack" lib\screens\app_shell.dart >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] IndexedStack found in app_shell.dart
) else (
    echo [ERROR] IndexedStack NOT found in app_shell.dart!
    echo This is the problem - navigation is broken!
    pause
    exit /b 1
)
echo.

echo [CHECK 2] Verifying screen files exist...
if exist lib\screens\dashboard_screen.dart (
    echo [OK] dashboard_screen.dart exists
) else (
    echo [ERROR] dashboard_screen.dart missing!
)

if exist lib\screens\analysis_screen.dart (
    echo [OK] analysis_screen.dart exists
) else (
    echo [ERROR] analysis_screen.dart missing!
)

if exist lib\screens\match_center_screen.dart (
    echo [OK] match_center_screen.dart exists
) else (
    echo [ERROR] match_center_screen.dart missing!
)

if exist lib\screens\coach_screen.dart (
    echo [OK] coach_screen.dart exists
) else (
    echo [ERROR] coach_screen.dart missing!
)

if exist lib\screens\news_screen.dart (
    echo [OK] news_screen.dart exists
) else (
    echo [ERROR] news_screen.dart missing!
)
echo.

echo [CHECK 3] Checking for Navigator.push in app_shell...
findstr /C:"Navigator.push" lib\screens\app_shell.dart >nul
if %ERRORLEVEL% EQU 0 (
    echo [ERROR] Navigator.push found! This breaks navigation!
    echo app_shell should use IndexedStack only!
) else (
    echo [OK] No Navigator.push found (correct)
)
echo.

echo [CHECK 4] Verifying screen widget names...
findstr /C:"DashboardBody" lib\screens\app_shell.dart >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] DashboardBody referenced
) else (
    echo [ERROR] DashboardBody NOT found!
)

findstr /C:"AnalysisBody" lib\screens\app_shell.dart >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] AnalysisBody referenced
) else (
    echo [ERROR] AnalysisBody NOT found!
)

findstr /C:"MatchCenterBody" lib\screens\app_shell.dart >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] MatchCenterBody referenced
) else (
    echo [ERROR] MatchCenterBody NOT found!
)

findstr /C:"CoachBody" lib\screens\app_shell.dart >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] CoachBody referenced
) else (
    echo [ERROR] CoachBody NOT found!
)

findstr /C:"NewsBody" lib\screens\app_shell.dart >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] NewsBody referenced
) else (
    echo [ERROR] NewsBody NOT found!
)
echo.

echo [CHECK 5] Docker container status...
docker ps | findstr "pitch_sense_app" >nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] Docker container is running
    docker ps | findstr "pitch_sense_app"
) else (
    echo [WARNING] Docker container is NOT running
    echo Run: docker-compose up -d
)
echo.

echo [CHECK 6] Testing localhost:8080...
curl -s -o nul -w "HTTP Status: %%{http_code}\n" http://localhost:8080 2>nul
if %ERRORLEVEL% EQU 0 (
    echo [OK] Server is responding
) else (
    echo [WARNING] Server not responding or curl not available
)
echo.

echo ========================================
echo MANUAL CHECKS:
echo ========================================
echo.
echo 1. Open http://localhost:8080 in browser
echo 2. Press F12 to open DevTools
echo 3. Go to Console tab
echo 4. Look for RED errors
echo 5. Click each bottom nav icon
echo 6. Check if screens switch
echo.
echo Common errors to look for:
echo - "Failed to load resource" (missing files)
echo - "Unexpected null value" (widget errors)
echo - "setState called after dispose" (lifecycle issues)
echo - JavaScript errors
echo.
echo ========================================
echo ARCHITECTURE CHECK:
echo ========================================
echo.
type lib\screens\app_shell.dart | findstr /C:"IndexedStack" /C:"_currentIndex" /C:"BottomNavigationBar"
echo.

pause
