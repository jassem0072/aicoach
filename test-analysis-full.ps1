# Complete Analysis Integration Test Script
# Tests: Auth → Upload → Analysis → Status Polling → Results

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  FOOTBALL ANALYSIS INTEGRATION TEST" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

$ErrorActionPreference = "Continue"

# Configuration
$BACKEND_URL = "http://localhost:3000"
$PYTHON_URL = "http://localhost:8000"
$TEST_EMAIL = "coach@test.com"
$TEST_PASSWORD = "test123"

# Helper function for API calls
function Invoke-ApiTest {
    param($Url, $Method = "GET", $Body = $null, $Headers = @{}, $Name)
    
    Write-Host "Testing: $Name" -ForegroundColor Yellow
    Write-Host "  → $Method $Url" -ForegroundColor Gray
    
    try {
        $params = @{
            Uri = $Url
            Method = $Method
            Headers = $Headers
            ContentType = "application/json"
        }
        
        if ($Body) {
            $params['Body'] = ($Body | ConvertTo-Json)
        }
        
        $response = Invoke-RestMethod @params -ErrorAction Stop
        Write-Host "  ✓ Success" -ForegroundColor Green
        return $response
    }
    catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "  ✗ Failed: HTTP $statusCode" -ForegroundColor Red
        Write-Host "  Error: $($_.Exception.Message)" -ForegroundColor Red
        return $null
    }
}

# Step 1: Check Python Analysis Service
Write-Host "`n1. Checking Python Analysis Service..." -ForegroundColor Cyan
try {
    $pythonHealth = Invoke-RestMethod -Uri "$PYTHON_URL/health" -ErrorAction Stop
    Write-Host "  ✓ Python API is running" -ForegroundColor Green
    Write-Host "    Model: $($pythonHealth.model)" -ForegroundColor Gray
} catch {
    Write-Host "  ✗ Python API is NOT running on port 8000" -ForegroundColor Red
    Write-Host "    Start it with: cd football_analysis-main && python analysis_api.py" -ForegroundColor Yellow
    exit 1
}

# Step 2: Check NestJS Backend
Write-Host "`n2. Checking NestJS Backend..." -ForegroundColor Cyan
try {
    Invoke-RestMethod -Uri "$BACKEND_URL" -ErrorAction Stop | Out-Null
} catch {
    if ($_.Exception.Response.StatusCode.value__ -eq 404) {
        Write-Host "  ✓ Backend is running (404 on root is expected)" -ForegroundColor Green
    } else {
        Write-Host "  ✗ Backend is NOT running on port 3000" -ForegroundColor Red
        Write-Host "    Start it with: cd backend && npm run start:dev" -ForegroundColor Yellow
        exit 1
    }
}

# Step 3: Register/Login
Write-Host "`n3. Authentication..." -ForegroundColor Cyan

# Try login first
$loginBody = @{
    email = $TEST_EMAIL
    password = $TEST_PASSWORD
}

$authResponse = Invoke-ApiTest -Url "$BACKEND_URL/auth/login" -Method POST -Body $loginBody -Name "Login"

if (-not $authResponse) {
    Write-Host "  → Trying registration..." -ForegroundColor Yellow
    $registerBody = @{
        email = $TEST_EMAIL
        password = $TEST_PASSWORD
        firstName = "Test"
        lastName = "Coach"
    }
    
    $authResponse = Invoke-ApiTest -Url "$BACKEND_URL/auth/register" -Method POST -Body $registerBody -Name "Register"
}

if (-not $authResponse) {
    Write-Host "  ✗ Authentication failed" -ForegroundColor Red
    exit 1
}

$token = $authResponse.access_token
$authHeaders = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

Write-Host "  ✓ Authenticated successfully" -ForegroundColor Green
Write-Host "    Token: $($token.Substring(0,20))..." -ForegroundColor Gray

# Step 4: Get existing videos
Write-Host "`n4. Getting existing videos..." -ForegroundColor Cyan
$videos = Invoke-ApiTest -Url "$BACKEND_URL/videos" -Headers $authHeaders -Name "Get Videos"

if ($videos) {
    Write-Host "  Found $($videos.Count) video(s)" -ForegroundColor Green
    
    if ($videos.Count -eq 0) {
        Write-Host "  ✗ No videos found. Please upload a video first." -ForegroundColor Red
        Write-Host "    Use the Flutter app: Coach tab → Upload Match Video" -ForegroundColor Yellow
        exit 1
    }
    
    # Use the first video
    $testVideo = $videos[0]
    Write-Host "  Using video: $($testVideo.title) (ID: $($testVideo.id))" -ForegroundColor Cyan
} else {
    Write-Host "  ✗ Failed to get videos" -ForegroundColor Red
    exit 1
}

# Step 5: Trigger Analysis
Write-Host "`n5. Triggering analysis..." -ForegroundColor Cyan
$videoId = $testVideo.id
$analysisResponse = Invoke-ApiTest -Url "$BACKEND_URL/videos/$videoId/analyze" -Method POST -Headers $authHeaders -Name "Trigger Analysis"

if (-not $analysisResponse) {
    Write-Host "  ✗ Failed to trigger analysis" -ForegroundColor Red
    Write-Host "  Check backend logs for errors" -ForegroundColor Yellow
    exit 1
}

$jobId = $analysisResponse.jobId
Write-Host "  ✓ Analysis started" -ForegroundColor Green
Write-Host "    Job ID: $jobId" -ForegroundColor Gray

# Step 6: Poll for status
Write-Host "`n6. Polling analysis status..." -ForegroundColor Cyan
Write-Host "  (This will take several minutes for large videos)" -ForegroundColor Gray

$maxPolls = 60
$pollInterval = 5
$pollCount = 0

while ($pollCount -lt $maxPolls) {
    Start-Sleep -Seconds $pollInterval
    $pollCount++
    
    $status = Invoke-ApiTest -Url "$BACKEND_URL/videos/$videoId/analysis-status" -Headers $authHeaders -Name "Status Check $pollCount"
    
    if ($status) {
        $progress = $status.progress
        $statusStr = $status.status
        $message = $status.message
        
        Write-Host "  [$pollCount] Progress: $progress% | Status: $statusStr" -ForegroundColor Cyan
        Write-Host "      Message: $message" -ForegroundColor Gray
        
        if ($statusStr -eq "completed") {
            Write-Host "  ✓ Analysis completed successfully!" -ForegroundColor Green
            break
        }
        
        if ($statusStr -eq "failed") {
            Write-Host "  ✗ Analysis failed!" -ForegroundColor Red
            Write-Host "  Error: $message" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "  ✗ Failed to get status" -ForegroundColor Red
    }
}

if ($pollCount -ge $maxPolls) {
    Write-Host "  ⚠ Timeout waiting for analysis to complete" -ForegroundColor Yellow
    exit 1
}

# Step 7: Get results
Write-Host "`n7. Retrieving analysis results..." -ForegroundColor Cyan
$videoDetails = Invoke-ApiTest -Url "$BACKEND_URL/videos/$videoId" -Headers $authHeaders -Name "Get Video Details"

if ($videoDetails -and $videoDetails.analysisData) {
    $analysis = $videoDetails.analysisData | ConvertFrom-Json
    
    Write-Host "`n========================================" -ForegroundColor Green
    Write-Host "  ANALYSIS RESULTS" -ForegroundColor Green
    Write-Host "========================================`n" -ForegroundColor Green
    
    Write-Host "Ball Control:" -ForegroundColor Yellow
    Write-Host "  Team 1: $($analysis.ball_possession_team1)%" -ForegroundColor Cyan
    Write-Host "  Team 2: $($analysis.ball_possession_team2)%" -ForegroundColor Cyan
    
    Write-Host "`nPlayer Stats:" -ForegroundColor Yellow
    if ($analysis.player_stats) {
        foreach ($stat in $analysis.player_stats) {
            Write-Host "  Player $($stat.player_id): $($stat.speed_kmh) km/h, $($stat.distance_m) m" -ForegroundColor Cyan
        }
    }
    
    Write-Host "`nOutput Files:" -ForegroundColor Yellow
    Write-Host "  Analyzed Video: $($videoDetails.analyzedVideoPath)" -ForegroundColor Cyan
    Write-Host "  Stream URL: $BACKEND_URL/videos/$videoId/analyzed-stream" -ForegroundColor Cyan
} else {
    Write-Host "  ✗ No analysis data found" -ForegroundColor Red
}

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "  TEST COMPLETE" -ForegroundColor Green
Write-Host "========================================`n" -ForegroundColor Green

Write-Host "You can now view the results in the Flutter app:" -ForegroundColor Cyan
Write-Host "  Coach tab → Click on video → View analysis results`n" -ForegroundColor Cyan
