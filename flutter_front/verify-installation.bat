@echo off
echo ========================================
echo Pitch Sense - Installation Verification
echo ========================================
echo.

echo Checking prerequisites...
echo.

REM Check Docker
echo [1/3] Checking Docker...
docker --version >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ❌ Docker is NOT installed
    echo    Download from: https://www.docker.com/products/docker-desktop
) else (
    docker --version
    echo ✅ Docker is installed
)
echo.

REM Check Flutter (optional)
echo [2/3] Checking Flutter (optional for Docker)...
flutter --version >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ⚠️  Flutter is NOT installed (not required for Docker)
    echo    Install from: https://flutter.dev/docs/get-started/install
) else (
    flutter --version | findstr Flutter
    echo ✅ Flutter is installed
)
echo.

REM Check project files
echo [3/3] Checking project files...
if exist "pubspec.yaml" (
    echo ✅ pubspec.yaml found
) else (
    echo ❌ pubspec.yaml missing
)

if exist "Dockerfile" (
    echo ✅ Dockerfile found
) else (
    echo ❌ Dockerfile missing
)

if exist "docker-compose.yml" (
    echo ✅ docker-compose.yml found
) else (
    echo ❌ docker-compose.yml missing
)

if exist "lib\main.dart" (
    echo ✅ lib\main.dart found
) else (
    echo ❌ lib\main.dart missing
)

echo.
echo ========================================
echo Verification Complete
echo ========================================
echo.

REM Check if Docker is running
docker info >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ⚠️  Docker is installed but not running
    echo    Please start Docker Desktop
    echo.
) else (
    echo ✅ Docker is running
    echo.
    echo Ready to build! Run:
    echo   docker-build.bat
    echo.
)

pause
