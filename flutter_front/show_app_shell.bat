@echo off
echo ========================================
echo CURRENT APP_SHELL.DART CONTENT
echo ========================================
echo.
type lib\screens\app_shell.dart
echo.
echo ========================================
echo KEY SECTIONS TO CHECK:
echo ========================================
echo.

echo Looking for IndexedStack...
findstr /N /C:"IndexedStack" lib\screens\app_shell.dart
echo.

echo Looking for _currentIndex...
findstr /N /C:"_currentIndex" lib\screens\app_shell.dart
echo.

echo Looking for screen widgets...
findstr /N /C:"DashboardBody\|AnalysisBody\|MatchCenterBody\|CoachBody\|NewsBody" lib\screens\app_shell.dart
echo.

echo Looking for BottomNavigationBar...
findstr /N /C:"BottomNavigationBar" lib\screens\app_shell.dart
echo.

pause
