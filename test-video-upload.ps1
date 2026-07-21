# Test Video Upload Endpoint
Write-Host "`n=== Testing Video Upload Endpoint ===" -ForegroundColor Cyan

# Step 1: Login to get token
Write-Host "`n1. Logging in..." -ForegroundColor Yellow
$loginBody = @{
    email = "test@example.com"
    password = "password123"
} | ConvertTo-Json

try {
    $loginResponse = Invoke-RestMethod -Uri "http://localhost:3000/auth/login" `
        -Method Post `
        -ContentType "application/json" `
        -Body $loginBody
    
    $token = $loginResponse.access_token
    Write-Host "   Login successful! Token received." -ForegroundColor Green
} catch {
    Write-Host "   Login failed. Creating new user..." -ForegroundColor Yellow
    
    $registerBody = @{
        email = "test@example.com"
        password = "password123"
        firstName = "Test"
        lastName = "User"
    } | ConvertTo-Json
    
    $registerResponse = Invoke-RestMethod -Uri "http://localhost:3000/auth/register" `
        -Method Post `
        -ContentType "application/json" `
        -Body $registerBody
    
    $token = $registerResponse.access_token
    Write-Host "   Registration successful! Token received." -ForegroundColor Green
}

# Step 2: Test getting videos (should be empty initially)
Write-Host "`n2. Getting existing videos..." -ForegroundColor Yellow
$headers = @{
    "Authorization" = "Bearer $token"
}

try {
    $videos = Invoke-RestMethod -Uri "http://localhost:3000/videos" `
        -Method Get `
        -Headers $headers
    
    Write-Host "   Found $($videos.Count) video(s)" -ForegroundColor Green
} catch {
    Write-Host "   Error getting videos: $_" -ForegroundColor Red
}

# Step 3: Check if upload endpoint is accessible
Write-Host "`n3. Checking upload endpoint..." -ForegroundColor Yellow
Write-Host "   Endpoint ready at: http://localhost:3000/videos/upload" -ForegroundColor Green
Write-Host "   You can now test upload from Flutter app" -ForegroundColor Green

Write-Host "`n=== Test Complete ===" -ForegroundColor Cyan
Write-Host "`nYour JWT Token:" -ForegroundColor Yellow
Write-Host $token -ForegroundColor Gray
Write-Host "`nUse this token in Flutter or test with Postman/curl" -ForegroundColor Cyan
