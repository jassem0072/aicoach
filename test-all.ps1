# ============================================
# AiCoach - Docker Test Suite
# Tests: Docker -> Services -> Python Analysis -> Backend
# ============================================

$ErrorActionPreference = "Continue"

$BACKEND_URL = "http://localhost:3000"
$PYTHON_URL = "http://localhost:8000"
$TEST_EMAIL = "coach@test.com"
$TEST_PASSWORD = "test123"
$ROOT = $PSScriptRoot
$PYTHON_DIR = Join-Path $ROOT "football_analysis-main"
$TEST_VIDEO = Join-Path $PYTHON_DIR "input_videos\pipeline_test.avi"

$PassCount = 0
$FailCount = 0
$WarnCount = 0
$script:pythonJobId = $null
$script:token = $null
$script:videoId = $null

function Test-Step {
    param(
        [string]$Name,
        [scriptblock]$Test,
        [switch]$Critical
    )
    
    Write-Host ""
    Write-Host "--- $Name ---" -ForegroundColor Cyan
    
    try {
        $result = & $Test
        if ($result -eq $true -or $result -eq $null) {
            Write-Host "  [PASS]" -ForegroundColor Green
            $script:PassCount++
            return $true
        } else {
            $msg = if ($result) { $result } else { "Unknown failure" }
            if ($Critical) {
                Write-Host "  [FAIL]: $msg" -ForegroundColor Red
                $script:FailCount++
            } else {
                Write-Host "  [WARN]: $msg" -ForegroundColor Yellow
                $script:WarnCount++
            }
            return $false
        }
    } catch {
        if ($Critical) {
            Write-Host "  [FAIL]: $($_.Exception.Message)" -ForegroundColor Red
            $script:FailCount++
        } else {
            Write-Host "  [WARN]: $($_.Exception.Message)" -ForegroundColor Yellow
            $script:WarnCount++
        }
        return $false
    }
}

function Wait-ForService {
    param(
        [string]$Url,
        [int]$TimeoutSec = 30
    )
    
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
        try {
            $null = Invoke-WebRequest -Uri $Url -Method Get -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
            return $true
        } catch {
            if ($_.Exception.Response.StatusCode.value__ -eq 404) { return $true }
            Start-Sleep -Milliseconds 500
        }
    }
    return $false
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  AiCoach - Docker Test Suite" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Root:       $ROOT" -ForegroundColor Gray
Write-Host "  Python Dir: $PYTHON_DIR" -ForegroundColor Gray
Write-Host "  Test Video: $TEST_VIDEO" -ForegroundColor Gray

# ============================================================
# SECTION 1: Docker Checks
# ============================================================

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  SECTION 1: Docker Environment" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

Test-Step -Name "Docker is Installed" -Critical -Test {
    $dockerVersion = docker --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "    $dockerVersion" -ForegroundColor Gray
        $true
    } else {
        return "Docker is not installed or not in PATH"
    }
}

Test-Step -Name "Docker is Running" -Critical -Test {
    $info = docker info 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "    Docker daemon is running" -ForegroundColor Gray
        $true
    } else {
        return "Docker daemon is not running. Start Docker Desktop."
    }
}

Test-Step -Name "Required Containers Running" -Critical -Test {
    $required = @("aicoach-analysis", "aicoach-backend", "aicoach-postgres")
    $missing = @()
    
    foreach ($container in $required) {
        $running = docker ps --filter "name=$container" --filter "status=running" --format "{{.Names}}" 2>&1
        if ($running -eq $container) {
            Write-Host "    [OK] $container is running" -ForegroundColor Gray
        } else {
            Write-Host "    [MISSING] $container" -ForegroundColor Red
            $missing += $container
        }
    }
    
    if ($missing.Count -gt 0) {
        return "Missing containers: $($missing -join ', '). Run: docker compose up -d"
    }
    $true
}

# ============================================================
# SECTION 2: Service Health Checks
# ============================================================

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  SECTION 2: Service Health Checks" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

Test-Step -Name "Python Analysis API Health" -Critical -Test {
    if (-not (Wait-ForService -Url "$PYTHON_URL/health" -TimeoutSec 15)) {
        return "Service not responding on $PYTHON_URL. Check: docker compose logs analysis-api"
    }
    $health = Invoke-RestMethod -Uri "$PYTHON_URL/health"
    Write-Host "    Model: $($health.model)" -ForegroundColor Gray
    Write-Host "    Status: $($health.status)" -ForegroundColor Gray
    if ($health.status -ne "ok") { return "Health check returned status: $($health.status)" }
    $true
}

Test-Step -Name "NestJS Backend Health" -Critical -Test {
    if (-not (Wait-ForService -Url "$BACKEND_URL" -TimeoutSec 15)) {
        return "Backend not responding on $BACKEND_URL. Check: docker compose logs backend"
    }
    Write-Host "    Backend responding on $BACKEND_URL" -ForegroundColor Gray
    $true
}

Test-Step -Name "Python Models Available" -Test {
    $modelPath = Join-Path $PYTHON_DIR "yolov8x.pt"
    $customModel = Join-Path $PYTHON_DIR "models\best.pt"
    
    if (Test-Path $modelPath) {
        $sizeMB = [math]::Round((Get-Item $modelPath).Length / 1MB, 1)
        Write-Host "    yolov8x.pt found ($sizeMB MB)" -ForegroundColor Gray
        $true
    } elseif (Test-Path $customModel) {
        $sizeMB = [math]::Round((Get-Item $customModel).Length / 1MB, 1)
        Write-Host "    models/best.pt found ($sizeMB MB)" -ForegroundColor Gray
        $true
    } else {
        return "No local model found - container will auto-download from ultralytics"
    }
}

Test-Step -Name "Test Video Available" -Critical -Test {
    if (-not (Test-Path $TEST_VIDEO)) {
        return "Test video not found at $TEST_VIDEO"
    }
    $sizeMB = [math]::Round((Get-Item $TEST_VIDEO).Length / 1MB, 1)
    Write-Host "    File: $TEST_VIDEO ($sizeMB MB)" -ForegroundColor Gray
    $true
}

# ============================================================
# SECTION 3: Direct Python Analysis Test
# ============================================================

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  SECTION 3: Direct Python Analysis" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

$script:pythonJobId = $null

Test-Step -Name "Start Direct Analysis Job" -Critical -Test {
    if (-not (Test-Path $TEST_VIDEO)) {
        return "Cannot start analysis - test video missing"
    }
    
    $body = @{
        video_path = "/app/input_videos/pipeline_test.avi"
        use_stubs = $false
    } | ConvertTo-Json
    
    $response = Invoke-RestMethod -Uri "$PYTHON_URL/analyze" -Method Post -ContentType "application/json" -Body $body -TimeoutSec 30
    
    if ($response.job_id) {
        $script:pythonJobId = $response.job_id
        Write-Host "    Job ID: $script:pythonJobId" -ForegroundColor Gray
        $true
    } else {
        $respJson = ($response | ConvertTo-Json) -replace '\{', '{{' -replace '\}', '}}'
        return "No job_id in response: $respJson"
    }
}

Test-Step -Name "Poll Analysis to Completion" -Critical -Test {
    if (-not $script:pythonJobId) { return "No job ID from previous step" }
    
    $maxPolls = 120
    $pollCount = 0
    $lastProgress = 0
    
    while ($pollCount -lt $maxPolls) {
        Start-Sleep -Seconds 2
        $pollCount++
        
        try {
            $status = Invoke-RestMethod -Uri "$PYTHON_URL/status/$script:pythonJobId" -TimeoutSec 10
            
            $pct = $status.progress
            $state = $status.status
            $msg = $status.message
            
            if ($pct -gt $lastProgress) {
                $barLen = 30
                $filled = [math]::Floor($pct / 100 * $barLen)
                $bar = ("#" * $filled) + ("-" * ($barLen - $filled))
                Write-Host "`r    [$bar] $pct% - $msg" -NoNewline -ForegroundColor Cyan
                $lastProgress = $pct
            }
            
            if ($state -eq "completed") {
                Write-Host ""
                Write-Host "    Status: COMPLETED" -ForegroundColor Green
                
                if ($status.result) {
                    $r = $status.result
                    Write-Host "    Total Frames: $($r.totalFrames)" -ForegroundColor Gray
                    Write-Host "    Resolution: $($r.resolution)" -ForegroundColor Gray
                    Write-Host "    Duration: $($r.durationSeconds)s" -ForegroundColor Gray
                    Write-Host "    FPS: $($r.fps)" -ForegroundColor Gray
                    Write-Host "    Total Players: $($r.totalPlayers)" -ForegroundColor Gray
                    Write-Host "    Peak On-Screen: $($r.peakPlayersOnScreen)" -ForegroundColor Gray
                    Write-Host "    Ball Control T1: $($r.ballControl.team1)%  T2: $($r.ballControl.team2)%" -ForegroundColor Gray
                    
                    if ($r.totalFrames -lt 10) {
                        return "Full-video fix FAILED: only $($r.totalFrames) frames processed (expected full video)"
                    }
                }
                return $true
            }
            
            if ($state -eq "failed") {
                Write-Host ""
                return "Analysis failed: $msg"
            }
        } catch {
            Write-Host "`n    [WARN] Poll error: $($_.Exception.Message)" -ForegroundColor DarkYellow
        }
    }
    
    return "Timeout after $maxPolls polls (~4 minutes)"
}

Test-Step -Name "Verify Output Files Exist" -Test {
    $outputDir = Join-Path $PYTHON_DIR "output_videos"
    $jobIdPattern = "*$script:pythonJobId*"
    
    $files = Get-ChildItem $outputDir -Filter $jobIdPattern -ErrorAction SilentlyContinue
    
    if ($files.Count -eq 0) {
        $allFiles = Get-ChildItem $outputDir -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5
        Write-Host "    No output for job $script:pythonJobId" -ForegroundColor DarkYellow
        Write-Host "    Recent files in output_videos/:" -ForegroundColor Gray
        foreach ($f in $allFiles) {
            $age = (Get-Date) - $f.LastWriteTime
            Write-Host "      $($f.Name) ($([math]::Round($f.Length / 1MB, 1)) MB, $($age.Minutes)m ago)" -ForegroundColor Gray
        }
        return "Output files not found for job $script:pythonJobId"
    }
    
    foreach ($f in $files) {
        $sizeMB = [math]::Round($f.Length / 1MB, 1)
        Write-Host "    [OK] $($f.Name) ($sizeMB MB)" -ForegroundColor Green
    }
    $true
}

# ============================================================
# SECTION 4: Backend Integration Tests
# ============================================================

Write-Host ""
Write-Host "============================================" -ForegroundColor Magenta
Write-Host "  SECTION 4: Backend Integration" -ForegroundColor Magenta
Write-Host "============================================" -ForegroundColor Magenta

$script:token = $null
$script:videoId = $null

Test-Step -Name "Authenticate (Register/Login)" -Critical -Test {
    $loginBody = @{ email = $TEST_EMAIL; password = $TEST_PASSWORD }
    
    try {
        $login = Invoke-RestMethod -Uri "$BACKEND_URL/auth/login" -Method Post -ContentType "application/json" -Body ($loginBody | ConvertTo-Json) -TimeoutSec 10
        $script:token = $login.access_token
        Write-Host "    Logged in as: $($login.user.email)" -ForegroundColor Gray
        $true
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        if ($statusCode -eq 401 -or $statusCode -eq 404) {
            $registerBody = @{ email = $TEST_EMAIL; password = $TEST_PASSWORD; firstName = "Test"; lastName = "Coach" }
            $reg = Invoke-RestMethod -Uri "$BACKEND_URL/auth/register" -Method Post -ContentType "application/json" -Body ($registerBody | ConvertTo-Json) -TimeoutSec 10
            $script:token = $reg.access_token
            Write-Host "    Registered: $($reg.user.email)" -ForegroundColor Gray
            $true
        } else {
            return "Auth failed: HTTP $statusCode - $($_.Exception.Message)"
        }
    }
}

Test-Step -Name "Upload Test Video" -Critical -Test {
    if (-not (Test-Path $TEST_VIDEO)) {
        return "Test video not found: $TEST_VIDEO"
    }
    if (-not $script:token) { return "No auth token - run auth test first" }
    
    Write-Host "    Uploading $TEST_VIDEO..." -ForegroundColor Gray
    
    $result = & curl.exe -s -X POST "$BACKEND_URL/videos/upload" `
        -H "Authorization: Bearer $script:token" `
        -F "video=@$TEST_VIDEO" `
        -F "title=Test Analysis $([DateTime]::Now.ToString('yyyyMMddHHmmss'))" `
        -F "Description=Automated test via test-all.ps1" `
        | ConvertFrom-Json
    
    if ($result.video -and $result.video.id) {
        $script:videoId = $result.video.id
        Write-Host "    Uploaded: ID=$script:videoId, Title='$($result.video.title)'" -ForegroundColor Gray
        $true
    } else {
        return "Upload failed: $($result | ConvertTo-Json)"
    }
}

Test-Step -Name "Trigger Analysis via Backend" -Critical -Test {
    if (-not $script:videoId) { return "No video ID - run upload test first" }
    if (-not $script:token) { return "No auth token" }
    
    $result = Invoke-RestMethod -Uri "$BACKEND_URL/videos/$script:videoId/analyze" -Method Post -Headers @{Authorization = "Bearer $script:token"} -TimeoutSec 30
    
    if ($result.jobId) {
        Write-Host "    Analysis Job ID: $($result.jobId)" -ForegroundColor Gray
        $true
    } else {
        $respJson = ($result | ConvertTo-Json) -replace '\{', '{{' -replace '\}', '}}'
        return "No jobId in response: $respJson"
    }
}

Test-Step -Name "Poll Backend Analysis Status" -Critical -Test {
    if (-not $script:videoId) { return "No video ID" }
    if (-not $script:token) { return "No auth token" }
    
    $maxPolls = 90
    $pollCount = 0
    $lastProgress = 0
    
    while ($pollCount -lt $maxPolls) {
        Start-Sleep -Seconds 3
        $pollCount++
        
        try {
            $status = Invoke-RestMethod -Uri "$BACKEND_URL/videos/$script:videoId/analysis-status" -Headers @{Authorization = "Bearer $script:token"} -TimeoutSec 10
            
            $pct = $status.progress
            $state = $status.status
            $msg = $status.message
            
            if ($pct -gt $lastProgress) {
                $barLen = 30
                $filled = [math]::Floor($pct / 100 * $barLen)
                $bar = ("#" * $filled) + ("-" * ($barLen - $filled))
                Write-Host "`r    [$bar] $pct% - $msg" -NoNewline -ForegroundColor Cyan
                $lastProgress = $pct
            }
            
            if ($state -eq "completed") {
                Write-Host ""
                Write-Host "    Status: COMPLETED" -ForegroundColor Green
                
                if ($status.result) {
                    $r = $status.result
                    Write-Host "    Frames: $($r.totalFrames) | Duration: $($r.durationSeconds)s | Players: $($r.totalPlayers)" -ForegroundColor Gray
                    
                    if ($r.totalFrames -lt 10) {
                        return "Full-video fix FAILED via backend: only $($r.totalFrames) frames"
                    }
                }
                return $true
            }
            
            if ($state -eq "failed") {
                Write-Host ""
                return "Analysis failed: $msg"
            }
        } catch {
            Write-Host "`n    [WARN] Poll error: $($_.Exception.Message)" -ForegroundColor DarkYellow
        }
    }
    
    return "Timeout after $maxPolls polls"
}

Test-Step -Name "Verify Video Details Include Analysis" -Test {
    if (-not $script:videoId) { return "No video ID" }
    if (-not $script:token) { return "No auth token" }
    
    $video = Invoke-RestMethod -Uri "$BACKEND_URL/videos/$script:videoId" -Headers @{Authorization = "Bearer $script:token"} -TimeoutSec 10
    
    if ($video.analysisStatus -ne "completed") {
        return "Video analysisStatus is '$($video.analysisStatus)' (expected 'completed')"
    }
    
    Write-Host "    analysisStatus: $($video.analysisStatus)" -ForegroundColor Gray
    Write-Host "    analyzedVideoFilename: $($video.analyzedVideoFilename)" -ForegroundColor Gray
    
    if ($video.analyzedVideoPath -and (Test-Path $video.analyzedVideoPath)) {
        $sizeMB = [math]::Round((Get-Item $video.analyzedVideoPath).Length / 1MB, 1)
        Write-Host "    Output file: $sizeMB MB" -ForegroundColor Gray
    }
    $true
}

# ============================================================
# SUMMARY
# ============================================================

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  TEST SUMMARY" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

$total = $PassCount + $FailCount + $WarnCount
Write-Host ""
Write-Host "  Total Tests:  $total" -ForegroundColor White
Write-Host "  [PASS] Passed:    $PassCount" -ForegroundColor Green
Write-Host "  [WARN] Warnings:  $WarnCount" -ForegroundColor Yellow
Write-Host "  [FAIL] Failed:    $FailCount" -ForegroundColor Red
Write-Host ""

if ($FailCount -eq 0) {
    Write-Host "  ALL CRITICAL TESTS PASSED!" -ForegroundColor Green
    Write-Host ""
    Write-Host "  Next steps:" -ForegroundColor Cyan
    Write-Host "    - Open Flutter Web: http://localhost" -ForegroundColor Gray
    Write-Host "    - Login: $TEST_EMAIL / $TEST_PASSWORD" -ForegroundColor Gray
    Write-Host "    - Go to Coach tab to view analyzed video" -ForegroundColor Gray
    
    if ($script:videoId) {
        Write-Host "    - Stream analyzed video:" -ForegroundColor Gray
        Write-Host "      $BACKEND_URL/videos/$script:videoId/analyzed-stream" -ForegroundColor Cyan
    }
} else {
    Write-Host "  Some tests failed. Review errors above." -ForegroundColor Red
    Write-Host ""
    Write-Host "  Troubleshooting:" -ForegroundColor Yellow
    Write-Host "    - Start Docker services: docker compose up -d" -ForegroundColor Gray
    Write-Host "    - Check logs: docker compose logs -f" -ForegroundColor Gray
    Write-Host "    - Ensure ports 3000, 8000, 5432 are free" -ForegroundColor Gray
    Write-Host "    - Rebuild if needed: docker compose build" -ForegroundColor Gray
}

Write-Host ""
exit $FailCount
