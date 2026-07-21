# ============================================
# AiCoach End-to-End Test Script
# Tests: Register → Login → Upload Video → Trigger Analysis → Poll Status
# ============================================

$BaseUrl = "http://localhost:3000"
$AnalysisUrl = "http://localhost:8000"

# Test user credentials
$Email = "coach@test.com"
$Password = "password123"
$FirstName = "Coach"
$LastName = "Tester"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  AiCoach - End-to-End Test" -ForegroundColor Cyan  
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# -----------------------------------------------
# 1. Check services are running
# -----------------------------------------------
Write-Host "[1/6] Checking services..." -ForegroundColor Yellow

try {
    $health = Invoke-RestMethod -Uri "$AnalysisUrl/health" -Method Get -TimeoutSec 5
    Write-Host "  [OK] Python Analysis API: OK (model: $($health.model))" -ForegroundColor Green
} catch {
    Write-Host "  [FAIL] Python Analysis API not running on $AnalysisUrl" -ForegroundColor Red
    Write-Host "     Start it with: cd football_analysis-main && py analysis_api.py" -ForegroundColor Gray
    exit 1
}

try {
    # Just test if backend responds (any endpoint)
    $null = Invoke-WebRequest -Uri "$BaseUrl" -Method Get -TimeoutSec 5 -ErrorAction SilentlyContinue
    Write-Host "  [OK] NestJS Backend: OK" -ForegroundColor Green
} catch {
    if ($_.Exception.Response.StatusCode -ne $null) {
        Write-Host "  [OK] NestJS Backend: OK (responding)" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] NestJS Backend not running on $BaseUrl" -ForegroundColor Red
        Write-Host "     Start it with: cd backend && npm run start:dev" -ForegroundColor Gray
        exit 1
    }
}

Write-Host ""

# -----------------------------------------------
# 2. Register a test user
# -----------------------------------------------
Write-Host "[2/6] Registering test user..." -ForegroundColor Yellow

$registerBody = @{
    email = $Email
    password = $Password
    firstName = $FirstName
    lastName = $LastName
} | ConvertTo-Json

try {
    $registerResult = Invoke-RestMethod -Uri "$BaseUrl/auth/register" `
        -Method Post `
        -ContentType "application/json" `
        -Body $registerBody `
        -TimeoutSec 10
    
    $Token = $registerResult.access_token
    $UserId = $registerResult.user.id
    Write-Host "  [OK] User registered: $Email (ID: $UserId)" -ForegroundColor Green
    Write-Host "  [OK] JWT Token received" -ForegroundColor Green
} catch {
    $statusCode = $_.Exception.Response.StatusCode.value__
    if ($statusCode -eq 409 -or $statusCode -eq 400) {
        Write-Host "  [WARN]  User already exists, logging in..." -ForegroundColor DarkYellow
        
        # Login instead
        $loginBody = @{
            email = $Email
            password = $Password
        } | ConvertTo-Json
        
        try {
            $loginResult = Invoke-RestMethod -Uri "$BaseUrl/auth/login" `
                -Method Post `
                -ContentType "application/json" `
                -Body $loginBody `
                -TimeoutSec 10
            
            $Token = $loginResult.access_token
            $UserId = $loginResult.user.id
            Write-Host "  [OK] Logged in as: $Email (ID: $UserId)" -ForegroundColor Green
        } catch {
            Write-Host "  [FAIL] Login failed: $_" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "  [FAIL] Registration failed (status: $statusCode): $_" -ForegroundColor Red
        exit 1
    }
}

$Headers = @{
    "Authorization" = "Bearer $Token"
}

Write-Host ""

# -----------------------------------------------
# 3. Login test
# -----------------------------------------------
Write-Host "[3/6] Verifying login..." -ForegroundColor Yellow

$loginBody = @{
    email = $Email
    password = $Password
} | ConvertTo-Json

try {
    $loginResult = Invoke-RestMethod -Uri "$BaseUrl/auth/login" `
        -Method Post `
        -ContentType "application/json" `
        -Body $loginBody `
        -TimeoutSec 10

    $Token = $loginResult.access_token
    Write-Host "  [OK] Login successful! User: $($loginResult.user.firstName) $($loginResult.user.lastName)" -ForegroundColor Green
    
    $Headers = @{
        "Authorization" = "Bearer $Token"
    }
} catch {
    Write-Host "  [FAIL] Login failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# -----------------------------------------------
# 4. Upload a test video
# -----------------------------------------------
Write-Host "[4/6] Uploading test video..." -ForegroundColor Yellow

# Check for test video in input_videos
$TestVideoDir = "$PSScriptRoot\football_analysis-main\input_videos"
$TestVideo = $null

if (Test-Path $TestVideoDir) {
    $videoFiles = Get-ChildItem $TestVideoDir -File | Where-Object { $_.Extension -match '\.(mp4|avi|mov|webm)$' }
    if ($videoFiles.Count -gt 0) {
        $TestVideo = $videoFiles[0].FullName
        Write-Host "  [VIDEO] Found test video: $($videoFiles[0].Name)" -ForegroundColor Gray
    }
}

if (-not $TestVideo) {
    Write-Host "  [WARN]  No test video found in football_analysis-main/input_videos/" -ForegroundColor DarkYellow
    Write-Host "     Creating a minimal test video with a solid color..." -ForegroundColor Gray
    
    # Create a tiny test video using Python/OpenCV
    $createVideoScript = @"
import cv2
import numpy as np
import os

output_dir = r'$PSScriptRoot\football_analysis-main\input_videos'
os.makedirs(output_dir, exist_ok=True)
output_path = os.path.join(output_dir, 'test_video.avi')

# Create a simple 3-second test video with colored rectangles
fourcc = cv2.VideoWriter_fourcc(*'XVID')
out = cv2.VideoWriter(output_path, fourcc, 24, (640, 480))

for i in range(72):  # 3 seconds at 24fps
    frame = np.zeros((480, 640, 3), dtype=np.uint8)
    frame[:] = (34, 139, 34)  # Green background (football field)
    
    # Draw some "players" as circles
    for j in range(6):
        x = int(100 + j * 80 + np.sin(i/10 + j) * 30)
        y = int(200 + np.cos(i/8 + j) * 50)
        color = (0, 0, 255) if j < 3 else (255, 0, 0)  # Red vs Blue teams
        cv2.circle(frame, (x, y), 15, color, -1)
    
    # Draw "ball"
    bx = int(320 + np.sin(i/5) * 100)
    by = int(240 + np.cos(i/7) * 80)
    cv2.circle(frame, (bx, by), 8, (255, 255, 255), -1)
    
    out.write(frame)

out.release()
print(f'Created test video: {output_path}')
"@
    
    $createVideoScript | py -
    $TestVideo = "$PSScriptRoot\football_analysis-main\input_videos\test_video.avi"
}

if (-not (Test-Path $TestVideo)) {
    Write-Host "  [FAIL] Could not create or find test video" -ForegroundColor Red
    exit 1
}

# Upload via multipart form
$boundary = [System.Guid]::NewGuid().ToString()
$fileBytes = [System.IO.File]::ReadAllBytes($TestVideo)
$fileName = [System.IO.Path]::GetFileName($TestVideo)
$fileBase64 = [System.Convert]::ToBase64String($fileBytes)

# Use curl for multipart upload (more reliable than PowerShell for this)
Write-Host "  Uploading $fileName ($(($fileBytes.Length / 1KB).ToString('N0')) KB)..." -ForegroundColor Gray

try {
    $uploadResult = & curl.exe -s -X POST "$BaseUrl/videos/upload" `
        -H "Authorization: Bearer $Token" `
        -F "video=@$TestVideo" `
        -F "title=Test Match Analysis" `
        -F "description=Automated test video for analysis pipeline" `
        | ConvertFrom-Json
    
    if ($uploadResult.video) {
        $VideoId = $uploadResult.video.id
        Write-Host "  [OK] Video uploaded! ID: $VideoId, Title: $($uploadResult.video.title)" -ForegroundColor Green
    } else {
        Write-Host "  [FAIL] Upload response unexpected: $($uploadResult | ConvertTo-Json)" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "  [FAIL] Upload failed: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# -----------------------------------------------
# 5. Trigger analysis
# -----------------------------------------------
Write-Host "[5/6] Triggering AI analysis on video $VideoId..." -ForegroundColor Yellow

try {
    $analyzeResult = Invoke-RestMethod -Uri "$BaseUrl/videos/$VideoId/analyze" `
        -Method Post `
        -Headers $Headers `
        -TimeoutSec 30

    $JobId = $analyzeResult.jobId
    Write-Host "  [OK] Analysis started! Job ID: $JobId" -ForegroundColor Green
} catch {
    Write-Host "  [FAIL] Analysis trigger failed: $_" -ForegroundColor Red
    $errorBody = $_.ErrorDetails.Message
    if ($errorBody) { Write-Host "     $errorBody" -ForegroundColor Gray }
    exit 1
}

Write-Host ""

# -----------------------------------------------
# 6. Poll for status
# -----------------------------------------------
Write-Host "[6/6] Polling analysis status..." -ForegroundColor Yellow
Write-Host ""

$maxPolls = 120  # Max 4 minutes of polling (2s intervals)
$pollCount = 0

while ($pollCount -lt $maxPolls) {
    try {
        $status = Invoke-RestMethod -Uri "$BaseUrl/videos/$VideoId/analysis-status" `
            -Method Get `
            -Headers $Headers `
            -TimeoutSec 10
        
        $pct = $status.progress
        $msg = $status.message
        $state = $status.status
        
        # Progress bar
        $barLen = 40
        $filled = [math]::Floor($pct / 100 * $barLen)
        $empty = $barLen - $filled
        $bar = ("#" * $filled) + ("-" * $empty)
        
        Write-Host "`r  [$bar] $pct% - $msg" -NoNewline -ForegroundColor Cyan
        
        if ($state -eq "completed") {
            Write-Host ""
            Write-Host ""
            Write-Host "  [OK] Analysis COMPLETE!" -ForegroundColor Green
            
            if ($status.result) {
                $r = $status.result
                Write-Host ""
                Write-Host "  +======================================+" -ForegroundColor Cyan
                Write-Host "  |       ANALYSIS RESULTS               |" -ForegroundColor Cyan
                Write-Host "  +======================================+" -ForegroundColor Cyan
                Write-Host "  | Total Frames:  $($r.totalFrames.ToString().PadLeft(20)) |" -ForegroundColor White
                Write-Host "  | Resolution:    $($r.resolution.PadLeft(20)) |" -ForegroundColor White
                Write-Host "  | Duration:      $("$($r.durationSeconds)s".PadLeft(20)) |" -ForegroundColor White
                Write-Host "  | FPS:           $($r.fps.ToString().PadLeft(20)) |" -ForegroundColor White
                Write-Host "  | Total Players: $($r.totalPlayers.ToString().PadLeft(20)) |" -ForegroundColor White
                Write-Host "  +======================================+" -ForegroundColor Cyan
                Write-Host "  | BALL CONTROL                         |" -ForegroundColor Yellow
                Write-Host "  | Team 1: $("$($r.ballControl.team1)%".PadLeft(28)) |" -ForegroundColor White
                Write-Host "  | Team 2: $("$($r.ballControl.team2)%".PadLeft(28)) |" -ForegroundColor White
                Write-Host "  +======================================+" -ForegroundColor Cyan
                Write-Host "  | Output Video: $($r.outputVideo.PadLeft(22)) |" -ForegroundColor White
                Write-Host "  +======================================+" -ForegroundColor Cyan
                
                if ($r.playerStats -and $r.playerStats.Count -gt 0) {
                    Write-Host ""
                    Write-Host "  Player Stats:" -ForegroundColor Yellow
                    Write-Host "  ID   Team   Speed(km/h)   Distance(m)" -ForegroundColor Gray
                    Write-Host "  ---- ------ ------------ ------------" -ForegroundColor Gray
                    foreach ($p in $r.playerStats) {
                        Write-Host "  $($p.playerId.ToString().PadRight(4)) T$($p.team.ToString().PadRight(5)) $($p.speed_kmh.ToString('N2').PadLeft(12)) $($p.distance_m.ToString('N2').PadLeft(12))" -ForegroundColor White
                    }
                }
            }
            break
        }
        elseif ($state -eq "failed") {
            Write-Host ""
            Write-Host "  [FAIL] Analysis FAILED: $msg" -ForegroundColor Red
            break
        }
        
        Start-Sleep -Seconds 2
        $pollCount++
    } catch {
        Write-Host ""
        Write-Host "  [WARN]  Poll error: $_" -ForegroundColor DarkYellow
        Start-Sleep -Seconds 3
        $pollCount++
    }
}

if ($pollCount -ge $maxPolls) {
    Write-Host ""
    Write-Host "  [TIMEOUT]  Timeout: Analysis still running after 4 minutes" -ForegroundColor DarkYellow
    Write-Host "     Check manually: curl http://localhost:3000/videos/$VideoId/analysis-status" -ForegroundColor Gray
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Test Complete!" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "To view in the app:" -ForegroundColor Gray
Write-Host "  1. Open Flutter Web app in Chrome" -ForegroundColor Gray
Write-Host "  2. Login with: $Email / $Password" -ForegroundColor Gray
Write-Host "  3. Go to Coach tab" -ForegroundColor Gray
Write-Host "  4. Click on the uploaded video" -ForegroundColor Gray
Write-Host ""
