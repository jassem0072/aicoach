# Test Analysis with Local Video
$videoPath = "C:\Users\USER\Downloads\vedios for testing scoutai\YTDown.com_YouTube_Media_gIBvZf-xf9o_002_720p_trimmed_trimmed (2)_trimmed.mp4"

Write-Host "Testing Video Analysis with Local File" -ForegroundColor Cyan
Write-Host "Video: $videoPath" -ForegroundColor Gray
Write-Host ""

# Step 1: Copy video to Docker volume
Write-Host "1. Copying video to Docker uploads folder..." -ForegroundColor Yellow
$testFilename = "test-video-$(Get-Date -Format 'yyyyMMddHHmmss').mp4"
Copy-Item $videoPath "C:\Users\USER\AiCoach\backend\uploads\videos\$testFilename"
Write-Host "   Copied as: $testFilename" -ForegroundColor Green
Write-Host ""

# Step 2: Call analysis API directly
Write-Host "2. Triggering analysis via Python API..." -ForegroundColor Yellow
$analysisBody = @{
    video_path = "/app/uploads/videos/$testFilename"
    video_id = 999
    use_stubs = $false
} | ConvertTo-Json

try {
    $response = Invoke-WebRequest -Uri "http://localhost:8000/analyze" `
        -Method POST `
        -ContentType "application/json" `
        -Body $analysisBody `
        -UseBasicParsing
    
    $result = $response.Content | ConvertFrom-Json
    Write-Host "   Analysis started!" -ForegroundColor Green
    Write-Host "   Job ID: $($result.job_id)" -ForegroundColor Gray
    $jobId = $result.job_id
} catch {
    Write-Host "   Failed to start analysis" -ForegroundColor Red
    Write-Host "   Error: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
Write-Host ""

# Step 3: Poll status
Write-Host "3. Monitoring analysis progress..." -ForegroundColor Yellow
Write-Host ""

$maxAttempts = 120  # 10 minutes
$attempt = 0

while ($attempt -lt $maxAttempts) {
    try {
        $statusResponse = Invoke-WebRequest -Uri "http://localhost:8000/status/$jobId" -UseBasicParsing
        $status = $statusResponse.Content | ConvertFrom-Json
        
        $progressBar = "=" * [Math]::Floor($status.progress / 5)
        $emptyBar = " " * (20 - [Math]::Floor($status.progress / 5))
        
        Write-Host "`r[$progressBar$emptyBar] $($status.progress)% - $($status.message)" -NoNewline -ForegroundColor Cyan
        
        if ($status.status -eq "completed") {
            Write-Host ""
            Write-Host ""
            Write-Host "Analysis Complete!" -ForegroundColor Green
            Write-Host "Output video: $($status.result.outputVideoPath)" -ForegroundColor Gray
            break
        }
        
        if ($status.status -eq "failed") {
            Write-Host ""
            Write-Host ""
            Write-Host "Analysis Failed: $($status.message)" -ForegroundColor Red
            break
        }
        
    } catch {
        Write-Host "Error polling status" -ForegroundColor Red
    }
    
    Start-Sleep -Seconds 5
    $attempt++
}

Write-Host ""
Write-Host ""
Write-Host "Test Complete!" -ForegroundColor Cyan
