@echo off
setlocal enabledelayedexpansion
echo ============================================
echo    AiCoach - One-Time Setup / Install Deps
echo ============================================
echo.

set ROOT=%~dp0
set FAIL=0

:: ----------------------------------------------------------------------
:: 1) Python analysis service dependencies
:: ----------------------------------------------------------------------
echo [1/4] Installing Python analysis dependencies...
where py >nul 2>nul
if errorlevel 1 (
  echo   [FAIL] Python launcher ^"py^" not found. Install Python 3 from https://python.org
  set FAIL=1
) else (
  py -m pip install --upgrade pip
  py -m pip install -r "%ROOT%football_analysis-main\requirements.txt"
  if errorlevel 1 (
    echo   [FAIL] pip install of requirements.txt failed
    set FAIL=1
  ) else (
    echo   [OK] Core Python dependencies installed
  )
)
echo.

:: ----------------------------------------------------------------------
:: 2) Optional: torch + ultralytics for REAL AI object detection
:: ----------------------------------------------------------------------
echo [2/4] Optional AI detection engine ^(torch + ultralytics^)
echo   Without this, analysis runs in stub mode ^(no live detection^).
set /p INSTALL_TORCH="  Install torch + ultralytics now? This is a large download (y/N): "
if /I "!INSTALL_TORCH!"=="y" (
  py -m pip install torch ultralytics
  if errorlevel 1 (
    echo   [WARN] torch/ultralytics install failed - analysis will use stub mode
  ) else (
    echo   [OK] torch + ultralytics installed - live detection enabled
  )
) else (
  echo   Skipped. Analysis will run in stub mode.
)
echo.

:: ----------------------------------------------------------------------
:: 3) NestJS backend dependencies
:: ----------------------------------------------------------------------
echo [3/4] Installing NestJS backend dependencies...
where npm >nul 2>nul
if errorlevel 1 (
  echo   [FAIL] npm not found. Install Node.js from https://nodejs.org
  set FAIL=1
) else (
  pushd "%ROOT%backend"
  call npm install
  if errorlevel 1 (
    echo   [FAIL] npm install failed
    set FAIL=1
  ) else (
    echo   [OK] Backend dependencies installed
  )
  popd
)
echo.

:: ----------------------------------------------------------------------
:: 4) Flutter frontend dependencies
:: ----------------------------------------------------------------------
echo [4/4] Installing Flutter frontend dependencies...
where flutter >nul 2>nul
if errorlevel 1 (
  echo   [WARN] flutter not found - skipping. Install from https://flutter.dev
) else (
  pushd "%ROOT%flutter_front"
  call flutter pub get
  if errorlevel 1 (
    echo   [WARN] flutter pub get failed
  ) else (
    echo   [OK] Flutter dependencies installed
  )
  popd
)
echo.

echo ============================================
if "%FAIL%"=="0" (
  echo   SETUP COMPLETE
  echo   Next: run start-all.bat  ^(or run-tests.bat to verify^)
) else (
  echo   SETUP FINISHED WITH ERRORS - see messages above
)
echo ============================================
echo.
pause
exit /b %FAIL%