# Test full flow: register, upload, analyze
$baseUrl = "http://localhost:3000"
$videoPath = "C:\Users\USER\Downloads\vedios for testing scoutai\YTDown.com_YouTube_Media_gIBvZf-xf9o_002_720p_trimmed_trimmed (2)_trimmed.mp4"
$testEmail = "testuser$([DateTime]::UtcNow.ToString('yyyyMMddHHmmss'))@example.com"

Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "FULL FLOW TEST" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

# Step 1: Register a new user
Write-Host ""
Write-Host "[1/6] Registering new user..." -ForegroundColor Yellow
$registerBody = @{
    email = $testEmail
    password = "test1234"
    firstName = "Test"
    lastName = "User"
} | ConvertTo-Json

try {
    $registerResponse = Invoke-RestMethod -Uri "$baseUrl/auth/register" -Method POST -Body $registerBody -ContentType "application/json"
    Write-Host "User registered successfully" -ForegroundColor Green
} catch {
    if ($_.Exception.Response.StatusCode -eq 400) {
        Write-Host "User already exists, attempting login..." -ForegroundColor Yellow
    } else {
        Write-Host "Registration failed: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

# Step 2: Login
Write-Host ""
Write-Host "[2/6] Logging in..." -ForegroundColor Yellow
$loginBody = @{
    email = $testEmail
    password = "test1234"
} | ConvertTo-Json

try {
    $loginResponse = Invoke-RestMethod -Uri "$baseUrl/auth/login" -Method POST -Body $loginBody -ContentType "application/json"
    $token = $loginResponse.access_token
    Write-Host "Login successful" -ForegroundColor Green
    Write-Host "  Token: $($token.Substring(0, 20))..." -ForegroundColor Gray
} catch {
    Write-Host "Login failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Step 3: Check if video file exists
Write-Host ""
Write-Host "[3/6] Checking video file..." -ForegroundColor Yellow
if (-not (Test-Path $videoPath)) {
    Write-Host "Video file not found: $videoPath" -ForegroundColor Red
    exit 1
}
$fileSize = (Get-Item $videoPath).Length
$fileSizeMB = [math]::Round($fileSize/1MB, 2)
Write-Host "Video file found - Size: $fileSizeMB MB" -ForegroundColor Green

# Step 4: Upload video
Write-Host ""
Write-Host "[4/6] Uploading video..." -ForegroundColor Yellow
$boundary = [System.Guid]::NewGuid().ToString()
$headers = @{
    Authorization = "Bearer $token"
}

try {
    # Read video file
    $videoBytes = [System.IO.File]::ReadAllBytes($videoPath)
    $fileName = Split-Path $videoPath -Leaf
    
    # Create multipart form data
    $LF = "`r`n"
    $bodyLines = (
        "--$boundary",
        "Content-Disposition: form-data; name=`"video`"; filename=`"$fileName`"",
        "Content-Type: video/mp4$LF",
        [System.Text.Encoding]::GetEncoding("iso-8859-1").GetString($videoBytes),
        "--$boundary",
        "Content-Disposition: form-data; name=`"title`"$LF",
        "Test Video Upload",
        "--$boundary--$LF"
    ) -join $LF

    $uploadResponse = Invoke-RestMethod -Uri "$baseUrl/videos/upload" -Method POST `
        -Headers $headers `
        -ContentType "multipart/form-data; boundary=$boundary" `
        -Body $bodyLines

    $videoId = $uploadResponse.video.id
    Write-Host "Video uploaded successfully" -ForegroundColor Green
    Write-Host "  Video ID: $videoId" -ForegroundColor Gray
    Write-Host "  Filename: $($uploadResponse.video.filename)" -ForegroundColor Gray
} catch {
    Write-Host "Upload failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "  Response: $($_.ErrorDetails.Message)" -ForegroundColor Red
    exit 1
}

# Step 5: Trigger analysis
Write-Host ""
Write-Host "[5/6] Triggering analysis..." -ForegroundColor Yellow
try {
    $analyzeResponse = Invoke-RestMethod -Uri "$baseUrl/videos/$videoId/analyze" -Method POST -Headers $headers
    $jobId = $analyzeResponse.jobId
    Write-Host "Analysis triggered successfully" -ForegroundColor Green
    Write-Host "  Job ID: $jobId" -ForegroundColor Gray
} catch {
    Write-Host "Analysis trigger failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "  Response: $($_.ErrorDetails.Message)" -ForegroundColor Red
    exit 1
}

# Step 6: Poll analysis status
Write-Host ""
Write-Host "[6/6] Polling analysis status..." -ForegroundColor Yellow
$maxPolls = 60
$pollCount = 0

while ($pollCount -lt $maxPolls) {
    try {
        Start-Sleep -Seconds 2
        $statusResponse = Invoke-RestMethod -Uri "$baseUrl/videos/$videoId/analysis-status" -Headers $headers
        $pollCount++
        
        $status = $statusResponse.status
        $progress = $statusResponse.progress
        $message = $statusResponse.message
        
        Write-Host "  Poll $pollCount/$maxPolls - Status: $status - Progress: $progress - Message: $message" -ForegroundColor Cyan
        
        if ($status -eq "completed") {
            Write-Host ""
            Write-Host "Analysis completed successfully!" -ForegroundColor Green
            Write-Host ""
            Write-Host "=== ANALYSIS RESULTS ===" -ForegroundColor Cyan
            Write-Host ($statusResponse.result | ConvertTo-Json -Depth 5) -ForegroundColor White
            break
        } elseif ($status -eq "failed" -or $status -eq "error") {
            Write-Host ""
            Write-Host "Analysis failed: $message" -ForegroundColor Red
            break
        }
    } catch {
        Write-Host "  Status check failed: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "    Response: $($_.ErrorDetails.Message)" -ForegroundColor Red
    }
}

if ($pollCount -ge $maxPolls) {
    Write-Host ""
    Write-Host "Polling timeout reached. Analysis may still be running." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=====================================" -ForegroundColor Cyan
Write-Host "TEST COMPLETE" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan
