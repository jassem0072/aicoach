@echo off
echo ========================================
echo Building Pitch Sense Flutter App
echo ========================================

echo.
echo [1/3] Installing Flutter dependencies...
call flutter pub get

if %ERRORLEVEL% NEQ 0 (
    echo Error: Failed to install dependencies
    exit /b %ERRORLEVEL%
)

echo.
echo [2/3] Building Flutter web app for production...
call flutter build web --release --web-renderer html

if %ERRORLEVEL% NEQ 0 (
    echo Error: Failed to build Flutter web app
    exit /b %ERRORLEVEL%
)

echo.
echo [3/3] Build completed successfully!
echo Output directory: build\web
echo.
echo To run with Docker:
echo   docker-compose up --build
echo.
echo To run locally:
echo   flutter run -d chrome
echo.
pause
