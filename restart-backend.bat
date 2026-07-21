@echo off
echo.
echo ========================================
echo   RESTARTING NESTJS BACKEND
echo ========================================
echo.

cd backend

echo Killing any existing Node processes...
taskkill /F /IM node.exe 2>nul
timeout /t 2 /nobreak >nul

echo.
echo Building backend...
call npm run build

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [ERROR] Build failed!
    pause
    exit /b 1
)

echo.
echo Starting backend server...
echo.
call npm run start:dev
