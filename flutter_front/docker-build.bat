@echo off
echo ========================================
echo Docker Build - Pitch Sense
echo ========================================

echo.
echo Building Docker image...
docker-compose build

if %ERRORLEVEL% NEQ 0 (
    echo Error: Docker build failed
    exit /b %ERRORLEVEL%
)

echo.
echo Starting containers...
docker-compose up -d

if %ERRORLEVEL% NEQ 0 (
    echo Error: Failed to start containers
    exit /b %ERRORLEVEL%
)

echo.
echo ========================================
echo SUCCESS!
echo ========================================
echo.
echo Application is running at: http://localhost:8080
echo.
echo To view logs:
echo   docker-compose logs -f
echo.
echo To stop:
echo   docker-compose down
echo.
pause
