# Test Backend Analysis Integration
Write-Host "Testing Backend Analysis Integration" -ForegroundColor Cyan
Write-Host ""

# Login first
Write-Host "1. Logging in..." -ForegroundColor Yellow
$loginBody = "{`"email`":`"testuser3429@example.com`",`"password`":`"test123456`"}"
$login = Invoke-WebRequest -Uri "http://localhost:3000/auth/login" -Method POST -ContentType "application/json" -Body $loginBody -UseBasicParsing
$loginData = $login.Content | ConvertFrom-Json
$token = $loginData.access_token
Write-Host "   Logged in successfully" -ForegroundColor Green
Write-Host ""

# Check if video 3 exists and trigger analysis
Write-Host "2. Checking video 3..." -ForegroundColor Yellow
try {
    $headers = @{ "Authorization" = "Bearer $token" }
    $video = Invoke-WebRequest -Uri "http://localhost:3000/videos/3" -Headers $headers -UseBasicParsing
    Write-Host "   Video exists" -ForegroundColor Green
    Write-Host ""
    
    # Trigger analysis
    Write-Host "3. Triggering analysis..." -ForegroundColor Yellow
    $analyze = Invoke-WebRequest -Uri "http://localhost:3000/videos/3/analyze" -Method POST -Headers $headers -ContentType "application/json" -UseBasicParsing
    $analyzeData = $analyze.Content | ConvertFrom-Json
    Write-Host "   Analysis started!" -ForegroundColor Green
    Write-Host "   Job ID: $($analyzeData.jobId)" -ForegroundColor Gray
    Write-Host ""
    
    # Poll status 5 times
    Write-Host "4. Monitoring status (5 polls)..." -ForegroundColor Yellow
    for ($i = 1; $i -le 5; $i++) {
        Start-Sleep -Seconds 3
        $status = Invoke-WebRequest -Uri "http://localhost:3000/videos/3/analysis-status" -Headers $headers -UseBasicParsing
        $statusData = $status.Content | ConvertFrom-Json
        Write-Host "   [$i/5] Progress: $($statusData.progress)% - $($statusData.message)" -ForegroundColor Cyan
    }
    
    Write-Host ""
    Write-Host "Backend integration working!" -ForegroundColor Green
    
} catch {
    Write-Host "   Error: $($_.Exception.Message)" -ForegroundColor Red
    if ($_.ErrorDetails) {
        Write-Host "   Details: $($_.ErrorDetails.Message)" -ForegroundColor Red
    }
}
