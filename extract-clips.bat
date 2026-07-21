@echo off
echo.
echo ========================================
echo   EXTRACT SHORT CLIPS FROM LONG VIDEO
echo ========================================
echo.

set INPUT=%1
set DURATION=%2

if "%INPUT%"=="" (
    echo Usage: extract-clips.bat input_video.mp4 duration_in_seconds
    echo.
    echo Examples:
    echo   extract-clips.bat myvideo.mp4 30    - Extract first 30 seconds
    echo   extract-clips.bat myvideo.mp4 60    - Extract first 1 minute
    echo   extract-clips.bat myvideo.mp4 120   - Extract first 2 minutes
    echo.
    pause
    exit /b 1
)

if "%DURATION%"=="" (
    set DURATION=30
    echo No duration specified, using default: 30 seconds
)

echo.
echo Input: %INPUT%
echo Duration: %DURATION% seconds
echo.

REM Get filename without extension
for %%F in ("%INPUT%") do (
    set FILENAME=%%~nF
    set EXTENSION=%%~xF
)

set OUTPUT=%FILENAME%_clip_%DURATION%s%EXTENSION%

echo Output will be: %OUTPUT%
echo.
echo Extracting clip...

ffmpeg -i "%INPUT%" -ss 00:00:00 -t %DURATION% -c copy "%OUTPUT%" -y

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ========================================
    echo   SUCCESS!
    echo ========================================
    echo.
    echo Clip saved: %OUTPUT%
    echo.
    echo You can now upload this shorter clip for faster analysis.
    echo.
) else (
    echo.
    echo ERROR: Failed to extract clip
    echo.
    echo Make sure ffmpeg is installed:
    echo   https://ffmpeg.org/download.html
    echo.
)

pause
