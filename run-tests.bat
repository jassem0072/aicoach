@echo off
setlocal
echo ============================================
echo    AiCoach - Run Analysis Pipeline Test
echo ============================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0test-analysis.ps1" %*
set EXITCODE=%ERRORLEVEL%
echo.
if %EXITCODE%==0 (
  echo Test finished: PASSED
) else (
  echo Test finished: FAILED ^(exit %EXITCODE%^)
)
echo.
pause
exit /b %EXITCODE%
