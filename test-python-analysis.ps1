# Quick Python Analysis API Test
# Tests if the Python service is actually processing videos

Write-Host "`n=== Python Analysis API Test ===" -ForegroundColor Cyan

$PYTHON_URL = "http://localhost:8000"

# 1. Health check
Write-Host "`n1. Health Check..." -ForegroundColor Yellow
try {
    $health = Invoke-RestMethod -Uri "$PYTHON_URL/health"
    Write-Host "  ✓ Python API is running" -ForegroundColor Green
    Write-Host "    Model: $($health.model)" -ForegroundColor Gray
    Write-Host "    Status: $($health.status)" -ForegroundColor Gray
} catch {
    Write-Host "  ✗ Python API is NOT running!" -ForegroundColor Red
    Write-Host "    Start with: cd football_analysis-main && python analysis_api.py" -ForegroundColor Yellow
    exit 1
}

# 2. Check if models exist
Write-Host "`n2. Checking YOLO Models..." -ForegroundColor Yellow
$modelsPath = "C:\Users\USER\AiCoach\football_analysis-main\models"

if (Test-Path $modelsPath) {
    $models = Get-ChildItem -Path $modelsPath -Filter "*.pt"
    if ($models.Count -gt 0) {
        Write-Host "  ✓ Found $($models.Count) model(s):" -ForegroundColor Green
        foreach ($model in $models) {
            Write-Host "    - $($model.Name)" -ForegroundColor Cyan
        }
    } else {
        Write-Host "  ⚠ No .pt model files found in models/" -ForegroundColor Yellow
        Write-Host "    Using default yolov8x (will auto-download)" -ForegroundColor Gray
    }
} else {
    Write-Host "  ⚠ Models directory not found" -ForegroundColor Yellow
}

# 3. Check active jobs
Write-Host "`n3. Checking Active Analysis Jobs..." -ForegroundColor Yellow
try {
    $jobs = Invoke-RestMethod -Uri "$PYTHON_URL/jobs"
    if ($jobs.Count -gt 0) {
        Write-Host "  Found $($jobs.Count) job(s):" -ForegroundColor Cyan
        foreach ($job in $jobs) {
            Write-Host "    Job $($job.job_id):" -ForegroundColor Yellow
            Write-Host "      Video: $($job.video_path)" -ForegroundColor Gray
            Write-Host "      Status: $($job.status)" -ForegroundColor Gray
            Write-Host "      Progress: $($job.progress)%" -ForegroundColor Gray
            Write-Host "      Stage: $($job.current_stage)" -ForegroundColor Gray
        }
    } else {
        Write-Host "  No active jobs" -ForegroundColor Gray
    }
} catch {
    Write-Host "  ⚠ Could not fetch jobs (endpoint may not exist)" -ForegroundColor Yellow
}

# 4. Check backend video files
Write-Host "`n4. Checking Uploaded Videos..." -ForegroundColor Yellow
$uploadsPath = "C:\Users\USER\AiCoach\backend\uploads\videos"

if (Test-Path $uploadsPath) {
    $videos = Get-ChildItem -Path $uploadsPath -Filter "*.mp4"
    if ($videos.Count -gt 0) {
        Write-Host "  ✓ Found $($videos.Count) uploaded video(s):" -ForegroundColor Green
        foreach ($video in $videos | Select-Object -First 5) {
            $sizeMB = [math]::Round($video.Length / 1MB, 2)
            Write-Host "    - $($video.Name) ($sizeMB MB)" -ForegroundColor Cyan
        }
    } else {
        Write-Host "  ⚠ No videos found in uploads/" -ForegroundColor Yellow
    }
} else {
    Write-Host "  ✗ Uploads directory not found" -ForegroundColor Red
}

# 5. Test analysis with a dummy request (dry-run)
Write-Host "`n5. Testing Analysis Endpoint..." -ForegroundColor Yellow
Write-Host "  (Skipping actual analysis to save time)" -ForegroundColor Gray
Write-Host "  To test real analysis, use: test-analysis-full.ps1" -ForegroundColor Gray

Write-Host "`n=== Test Complete ===" -ForegroundColor Green
Write-Host "`nPython service is ready. Next steps:" -ForegroundColor Cyan
Write-Host "  1. Start backend: cd backend && npm run start:dev" -ForegroundColor Gray
Write-Host "  2. Upload a video via Flutter app" -ForegroundColor Gray
Write-Host "  3. Click 'Analyze Match' button" -ForegroundColor Gray
Write-Host "  4. Or run: .\test-analysis-full.ps1`n" -ForegroundColor Gray
