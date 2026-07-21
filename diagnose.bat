@echo off
setlocal
set LOG=%~dp0diagnose-log.txt
echo AiCoach Diagnostics > "%LOG%"
echo Generated: %DATE% %TIME% >> "%LOG%"
echo ============================================ >> "%LOG%"

echo. >> "%LOG%"
echo === [1] Tooling versions === >> "%LOG%"
echo --- py --version --- >> "%LOG%"
py --version >> "%LOG%" 2>&1
echo --- node --version --- >> "%LOG%"
node --version >> "%LOG%" 2>&1
echo --- npm --version --- >> "%LOG%"
call npm --version >> "%LOG%" 2>&1
echo --- where flutter --- >> "%LOG%"
where flutter >> "%LOG%" 2>&1

echo. >> "%LOG%"
echo === [2] torch / ultralytics installed? === >> "%LOG%"
py -c "import torch, ultralytics; print('ML OK', torch.__version__, ultralytics.__version__)" >> "%LOG%" 2>&1

echo. >> "%LOG%"
echo === [3] imageio-ffmpeg present? === >> "%LOG%"
py -c "from imageio_ffmpeg import get_ffmpeg_exe; print('FFMPEG', get_ffmpeg_exe())" >> "%LOG%" 2>&1

echo. >> "%LOG%"
echo === [4] analysis_api imports? === >> "%LOG%"
pushd "%~dp0football_analysis-main"
py -c "import analysis_api; print('IMPORT_OK torch_available=', analysis_api.TORCH_AVAILABLE, 'model=', analysis_api.MODEL_PATH)" >> "%LOG%" 2>&1
popd

echo. >> "%LOG%"
echo === [5] Backend TypeScript compile === >> "%LOG%"
pushd "%~dp0backend"
call npx tsc -p tsconfig.json --noEmit >> "%LOG%" 2>&1
echo tsc exit code: %ERRORLEVEL% >> "%LOG%"
popd

echo. >> "%LOG%"
echo === [6] Analysis pipeline end-to-end test === >> "%LOG%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0test-analysis.ps1" >> "%LOG%" 2>&1
echo test-analysis exit code: %ERRORLEVEL% >> "%LOG%"

echo. >> "%LOG%"
echo === [7] Leftover test video? === >> "%LOG%"
if exist "%~dp0football_analysis-main\input_videos\pipeline_test.avi" (
  echo LEFTOVER: pipeline_test.avi still exists >> "%LOG%"
) else (
  echo clean: pipeline_test.avi removed >> "%LOG%"
)

echo. >> "%LOG%"
echo === [8] output_videos contents === >> "%LOG%"
dir "%~dp0football_analysis-main\output_videos" >> "%LOG%" 2>&1

echo ============================================ >> "%LOG%"
echo DONE >> "%LOG%"

echo.
echo Diagnostics complete. Log written to:
echo   %LOG%
echo.
type "%LOG%"
echo.
pause
