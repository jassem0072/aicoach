# Debug Stuck Analysis at 10%
# Checks Python logs, backend status, and identifies the bottleneck

Write-Host "`n=== Debugging Stuck Analysis ===" -ForegroundColor Cyan

$BACKEND_URL = "http://localhost:3000"
$PYTHON_URL = "http://localhost:8000"

# Helper to make API calls with better error handling
function Get-ApiResponse {
    param($Url, $Headers = @{})
    try {
        return Invoke-RestMethod -Uri $Url -Headers $Headers -ErrorAction Stop
    }
    catch {
        Write-Host "  Error calling $Url : $_" -ForegroundColor Red
        return $null
    }
}

# 1. Check Python service
Write-Host "`n1. Python Service Status..." -ForegroundColor Yellow
$health = Get-ApiResponse "$PYTHON_URL/health"
if ($health) {
    Write-Host "  ✓ Running (Model: $($health.model))" -ForegroundColor Green
} else {
    Write-Host "  ✗ Python service is DOWN!" -ForegroundColor Red
    Write-Host "    This is why analysis is stuck." -ForegroundColor Red
    Write-Host "    Start it: cd football_analysis-main && python analysis_api.py" -ForegroundColor Yellow
    exit 1
}

# 2. Get auth token
Write-Host "`n2. Getting Auth Token..." -ForegroundColor Yellow
$loginBody = @{
    email = "coach@test.com"
    password = "test123"
} | ConvertTo-Json

try {
    $auth = Invoke-RestMethod -Uri "$BACKEND_URL/auth/login" `
        -Method Post `
        -ContentType "application/json" `
        -Body $loginBody
    $token = $auth.access_token
    Write-Host "  ✓ Authenticated" -ForegroundColor Green
}
catch {
    Write-Host "  ✗ Auth failed (using old credentials?)" -ForegroundColor Red
    Write-Host "    Try: coach@test.com / test123" -ForegroundColor Yellow
    
    # Try to register
    $regBody = @{
        email = "coach@test.com"
        password = "test123"
        firstName = "Coach"
        lastName = "Test"
    } | ConvertTo-Json
    
    try {
        $auth = Invoke-RestMethod -Uri "$BACKEND_URL/auth/register" `
            -Method Post `
            -ContentType "application/json" `
            -Body $regBody
        $token = $auth.access_token
        Write-Host "  ✓ Registered new account" -ForegroundColor Green
    }
    catch {
        Write-Host "  ✗ Could not authenticate" -ForegroundColor Red
        exit 1
    }
}

$headers = @{
    "Authorization" = "Bearer $token"
}

# 3. Get videos
Write-Host "`n3. Checking Videos..." -ForegroundColor Yellow
$videos = Get-ApiResponse "$BACKEND_URL/videos" $headers

if (-not $videos -or $videos.Count -eq 0) {
    Write-Host "  ✗ No videos found" -ForegroundColor Red
    exit 1
}

Write-Host "  Found $($videos.Count) video(s)" -ForegroundColor Green

# Find videos with analysis in progress
$analyzing = $videos | Where-Object { $_.analysisStatus -eq "processing" }

if ($analyzing.Count -eq 0) {
    Write-Host "  No videos currently being analyzed" -ForegroundColor Gray
    Write-Host "  All videos:" -ForegroundColor Yellow
    foreach ($v in $videos) {
        Write-Host "    - $($v.title) (ID: $($v.id), Status: $($v.analysisStatus))" -ForegroundColor Cyan
    }
    exit 0
}

Write-Host "  Found $($analyzing.Count) video(s) being analyzed:" -ForegroundColor Yellow
foreach ($v in $analyzing) {
    Write-Host "    - $($v.title) (ID: $($v.id))" -ForegroundColor Cyan
}

# 4. Check analysis status for each
foreach ($video in $analyzing) {
    Write-Host "`n4. Analyzing Video: $($video.title) (ID: $($video.id))" -ForegroundColor Cyan
    
    $status = Get-ApiResponse "$BACKEND_URL/videos/$($video.id)/analysis-status" $headers
    
    if ($status) {
        Write-Host "  Status: $($status.status)" -ForegroundColor Yellow
        Write-Host "  Progress: $($status.progress)%" -ForegroundColor Yellow
        Write-Host "  Stage: $($status.current_stage)" -ForegroundColor Yellow
        Write-Host "  Message: $($status.message)" -ForegroundColor Gray
        
        if ($status.progress -eq 10) {
            Write-Host "`n  ⚠ STUCK AT 10% (Detecting players YOLO)" -ForegroundColor Red
            Write-Host "  Possible causes:" -ForegroundColor Yellow
            Write-Host "    1. Python service crashed during processing" -ForegroundColor Gray
            Write-Host "    2. Video file too large or corrupted" -ForegroundColor Gray
            Write-Host "    3. YOLO model not loading properly" -ForegroundColor Gray
            Write-Host "    4. Insufficient RAM/CPU resources" -ForegroundColor Gray
            
            # Check Python console output
            Write-Host "`n  Recommendations:" -ForegroundColor Cyan
            Write-Host "    1. Check Python console for error messages" -ForegroundColor Gray
            Write-Host "    2. Check video file size in backend/uploads/videos/" -ForegroundColor Gray
            Write-Host "    3. Try with a shorter video (<10 seconds)" -ForegroundColor Gray
            Write-Host "    4. Restart Python service: Ctrl+C then python analysis_api.py" -ForegroundColor Gray
        }
    } else {
        Write-Host "  ✗ Could not get status" -ForegroundColor Red
    }
}

# 5. Check Python service logs (if accessible)
Write-Host "`n5. Python Service Check..." -ForegroundColor Yellow
try {
    $jobs = Invoke-RestMethod -Uri "$PYTHON_URL/jobs" -ErrorAction Stop
    if ($jobs) {
        Write-Host "  Active Python jobs: $($jobs.Count)" -ForegroundColor Cyan
        foreach ($job in $jobs) {
            Write-Host "    Job $($job.job_id): $($job.status) at $($job.progress)%" -ForegroundColor Gray
        }
    }
}
catch {
    Write-Host "  Could not get Python job list" -ForegroundColor Yellow
}

Write-Host "`n=== Debug Complete ===" -ForegroundColor Green
Write-Host "`nIf stuck at 10%, check the Python console terminal for errors.`n" -ForegroundColor Cyan
