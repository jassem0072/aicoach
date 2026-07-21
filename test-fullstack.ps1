# ================================================
# Pitch Sense Full Stack Integration Test
# ================================================

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  PITCH SENSE - Full Stack Test Suite" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$ErrorActionPreference = "Continue"

# Test Results Tracking
$tests = @{
    Total = 0
    Passed = 0
    Failed = 0
    Skipped = 0
}

function Write-TestHeader {
    param([string]$Title)
    Write-Host ""
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Blue
    Write-Host "  $Title" -ForegroundColor Blue
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Blue
    Write-Host ""
}

function Write-TestResult {
    param(
        [string]$TestName,
        [bool]$Passed,
        [string]$Message = ""
    )
    
    $script:tests.Total++
    
    if ($Passed) {
        Write-Host "  ✅ PASS: $TestName" -ForegroundColor Green
        $script:tests.Passed++
    } else {
        Write-Host "  ❌ FAIL: $TestName" -ForegroundColor Red
        $script:tests.Failed++
    }
    
    if ($Message) {
        Write-Host "     → $Message" -ForegroundColor Gray
    }
}

function Test-Port {
    param([int]$Port)
    
    try {
        $connection = Test-NetConnection -ComputerName localhost -Port $Port -WarningAction SilentlyContinue -InformationLevel Quiet
        return $connection
    } catch {
        return $false
    }
}

# ============================================
# TEST 1: Environment Check
# ============================================
Write-TestHeader "1. Environment Checks"

# Check Node.js
try {
    $nodeVersion = node --version 2>$null
    Write-TestResult "Node.js installed" $true "Version: $nodeVersion"
} catch {
    Write-TestResult "Node.js installed" $false "Node.js not found in PATH"
}

# Check Flutter
try {
    $flutterVersion = flutter --version 2>&1 | Select-String "Flutter" | Select-Object -First 1
    Write-TestResult "Flutter installed" $true "$flutterVersion"
} catch {
    Write-TestResult "Flutter installed" $false "Flutter not found in PATH"
}

# Check npm
try {
    $npmVersion = npm --version 2>$null
    Write-TestResult "npm installed" $true "Version: $npmVersion"
} catch {
    Write-TestResult "npm installed" $false "npm not found in PATH"
}

# ============================================
# TEST 2: Project Structure
# ============================================
Write-TestHeader "2. Project Structure"

$backendPath = "C:\Users\USER\AiCoach\backend"
$frontendPath = "C:\Users\USER\AiCoach\flutter_front"

Write-TestResult "Backend folder exists" (Test-Path $backendPath) $backendPath
Write-TestResult "Frontend folder exists" (Test-Path $frontendPath) $frontendPath
Write-TestResult "Backend package.json exists" (Test-Path "$backendPath\package.json")
Write-TestResult "Backend src folder exists" (Test-Path "$backendPath\src")
Write-TestResult "Frontend pubspec.yaml exists" (Test-Path "$frontendPath\pubspec.yaml")
Write-TestResult "Frontend lib folder exists" (Test-Path "$frontendPath\lib")

# ============================================
# TEST 3: Backend Dependencies
# ============================================
Write-TestHeader "3. Backend Dependencies"

$nodeModulesExists = Test-Path "$backendPath\node_modules"
Write-TestResult "node_modules installed" $nodeModulesExists

if ($nodeModulesExists) {
    $packageJson = Get-Content "$backendPath\package.json" | ConvertFrom-Json
    $requiredDeps = @("@nestjs/core", "@nestjs/typeorm", "@nestjs/jwt", "typeorm", "sqlite3", "bcrypt")
    
    foreach ($dep in $requiredDeps) {
        $installed = Test-Path "$backendPath\node_modules\$dep"
        Write-TestResult "$dep installed" $installed
    }
}

# ============================================
# TEST 4: Backend Service Status
# ============================================
Write-TestHeader "4. Backend Service Status"

Write-Host "  Checking if backend is running on port 3000..." -ForegroundColor Yellow
$backendRunning = Test-Port -Port 3000

if ($backendRunning) {
    Write-TestResult "Backend service running" $true "Port 3000 is open"
    
    # Test API endpoint
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:3000/matches/live" -UseBasicParsing -TimeoutSec 5
        Write-TestResult "Backend API responding" $true "Status: $($response.StatusCode)"
    } catch {
        Write-TestResult "Backend API responding" $false "Cannot reach API endpoint"
    }
} else {
    Write-TestResult "Backend service running" $false "Port 3000 is not open"
    Write-Host "     → Run: cd backend && npm run start:dev" -ForegroundColor Yellow
}

# ============================================
# TEST 5: API Endpoint Tests
# ============================================
if ($backendRunning) {
    Write-TestHeader "5. API Endpoint Tests"
    
    # Test public endpoints
    $endpoints = @(
        @{ Name = "GET /matches/live"; Url = "http://localhost:3000/matches/live" },
        @{ Name = "GET /matches/upcoming"; Url = "http://localhost:3000/matches/upcoming" },
        @{ Name = "GET /news"; Url = "http://localhost:3000/news" },
        @{ Name = "GET /news?category=tactical"; Url = "http://localhost:3000/news?category=tactical" }
    )
    
    foreach ($endpoint in $endpoints) {
        try {
            $response = Invoke-WebRequest -Uri $endpoint.Url -UseBasicParsing -TimeoutSec 5
            $success = $response.StatusCode -eq 200
            Write-TestResult $endpoint.Name $success "Status: $($response.StatusCode)"
        } catch {
            Write-TestResult $endpoint.Name $false "Error: $($_.Exception.Message)"
        }
    }
    
    # ============================================
    # TEST 6: Authentication Flow
    # ============================================
    Write-TestHeader "6. Authentication Flow"
    
    $timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $testEmail = "test$timestamp@pitchsense.com"
    $testPassword = "TestPass123!"
    
    Write-Host "  Using test credentials:" -ForegroundColor Gray
    Write-Host "    Email: $testEmail" -ForegroundColor Gray
    Write-Host "    Password: $testPassword" -ForegroundColor Gray
    Write-Host ""
    
    # Test registration
    try {
        $registerBody = @{
            email = $testEmail
            password = $testPassword
            firstName = "Test"
            lastName = "Player"
        } | ConvertTo-Json
        
        $registerResponse = Invoke-WebRequest `
            -Uri "http://localhost:3000/auth/register" `
            -Method POST `
            -Body $registerBody `
            -ContentType "application/json" `
            -UseBasicParsing
        
        $success = $registerResponse.StatusCode -eq 201 -or $registerResponse.StatusCode -eq 200
        Write-TestResult "POST /auth/register" $success "Status: $($registerResponse.StatusCode)"
        
        if ($success) {
            $authData = $registerResponse.Content | ConvertFrom-Json
            $token = $authData.access_token
            
            Write-Host "     → Token received: $($token.Substring(0, 30))..." -ForegroundColor Gray
            
            # Test protected endpoints with token
            Write-Host ""
            Write-Host "  Testing protected endpoints..." -ForegroundColor Yellow
            Write-Host ""
            
            $authHeaders = @{
                Authorization = "Bearer $token"
            }
            
            # Get profile
            try {
                $profileResponse = Invoke-WebRequest `
                    -Uri "http://localhost:3000/users/profile" `
                    -Headers $authHeaders `
                    -UseBasicParsing
                
                Write-TestResult "GET /users/profile (protected)" ($profileResponse.StatusCode -eq 200)
            } catch {
                Write-TestResult "GET /users/profile (protected)" $false
            }
            
            # Get stats
            try {
                $statsResponse = Invoke-WebRequest `
                    -Uri "http://localhost:3000/stats/latest" `
                    -Headers $authHeaders `
                    -UseBasicParsing
                
                # 200 means stats exist, 404 means no stats yet (both are acceptable)
                $success = $statsResponse.StatusCode -eq 200
                Write-TestResult "GET /stats/latest (protected)" $true "No stats yet (expected for new user)"
            } catch {
                if ($_.Exception.Response.StatusCode -eq 404) {
                    Write-TestResult "GET /stats/latest (protected)" $true "No stats yet (expected for new user)"
                } else {
                    Write-TestResult "GET /stats/latest (protected)" $false
                }
            }
            
            # Create stat
            try {
                $statBody = @{
                    passAccuracy = 88.4
                    distance = 10.2
                    topSpeed = 34.8
                } | ConvertTo-Json
                
                $createStatResponse = Invoke-WebRequest `
                    -Uri "http://localhost:3000/stats" `
                    -Method POST `
                    -Headers $authHeaders `
                    -Body $statBody `
                    -ContentType "application/json" `
                    -UseBasicParsing
                
                Write-TestResult "POST /stats (protected)" ($createStatResponse.StatusCode -eq 201)
            } catch {
                Write-TestResult "POST /stats (protected)" $false
            }
            
            # Test login with created account
            try {
                $loginBody = @{
                    email = $testEmail
                    password = $testPassword
                } | ConvertTo-Json
                
                $loginResponse = Invoke-WebRequest `
                    -Uri "http://localhost:3000/auth/login" `
                    -Method POST `
                    -Body $loginBody `
                    -ContentType "application/json" `
                    -UseBasicParsing
                
                Write-TestResult "POST /auth/login" ($loginResponse.StatusCode -eq 200 -or $loginResponse.StatusCode -eq 201)
            } catch {
                Write-TestResult "POST /auth/login" $false
            }
        }
    } catch {
        Write-TestResult "POST /auth/register" $false "Error: $($_.Exception.Message)"
    }
    
    # ============================================
    # TEST 7: Error Handling
    # ============================================
    Write-TestHeader "7. Error Handling Tests"
    
    # Test duplicate email
    try {
        $dupBody = @{
            email = $testEmail
            password = "AnotherPass"
            firstName = "Dup"
            lastName = "User"
        } | ConvertTo-Json
        
        $dupResponse = Invoke-WebRequest `
            -Uri "http://localhost:3000/auth/register" `
            -Method POST `
            -Body $dupBody `
            -ContentType "application/json" `
            -UseBasicParsing
        
        Write-TestResult "Duplicate email rejection" $false "Should have failed with 409"
    } catch {
        $is409 = $_.Exception.Response.StatusCode -eq 409 -or $_.Exception.Message -match "409"
        Write-TestResult "Duplicate email rejection" $is409 "Correctly returned 409 Conflict"
    }
    
    # Test wrong password
    try {
        $wrongBody = @{
            email = $testEmail
            password = "WrongPassword"
        } | ConvertTo-Json
        
        $wrongResponse = Invoke-WebRequest `
            -Uri "http://localhost:3000/auth/login" `
            -Method POST `
            -Body $wrongBody `
            -ContentType "application/json" `
            -UseBasicParsing
        
        Write-TestResult "Wrong password rejection" $false "Should have failed with 401"
    } catch {
        $is401 = $_.Exception.Response.StatusCode -eq 401 -or $_.Exception.Message -match "401"
        Write-TestResult "Wrong password rejection" $is401 "Correctly returned 401 Unauthorized"
    }
} else {
    Write-Host ""
    Write-Host "  ⚠️  Skipping API tests - backend not running" -ForegroundColor Yellow
    $script:tests.Skipped += 10
}

# ============================================
# TEST 8: Frontend Files
# ============================================
Write-TestHeader "8. Frontend Files Check"

$frontendFiles = @(
    "lib\main.dart",
    "lib\screens\login_screen.dart",
    "lib\screens\signup_screen.dart",
    "lib\screens\app_shell.dart",
    "lib\screens\dashboard_screen.dart",
    "lib\screens\analysis_screen.dart",
    "lib\services\auth_service.dart",
    "lib\services\api_service.dart"
)

foreach ($file in $frontendFiles) {
    $fullPath = "$frontendPath\$file"
    $exists = Test-Path $fullPath
    Write-TestResult "File exists: $file" $exists
}

# ============================================
# TEST 9: Database
# ============================================
Write-TestHeader "9. Database Check"

$dbPath = "$backendPath\pitch_sense.db"
$dbExists = Test-Path $dbPath

Write-TestResult "SQLite database exists" $dbExists $dbPath

if ($dbExists) {
    $dbSize = (Get-Item $dbPath).Length
    Write-Host "     → Database size: $dbSize bytes" -ForegroundColor Gray
}

# ============================================
# FINAL SUMMARY
# ============================================
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "           TEST SUMMARY" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Total Tests:   $($tests.Total)" -ForegroundColor White
Write-Host "  ✅ Passed:     $($tests.Passed)" -ForegroundColor Green
Write-Host "  ❌ Failed:     $($tests.Failed)" -ForegroundColor Red
Write-Host "  ⊘  Skipped:    $($tests.Skipped)" -ForegroundColor Yellow
Write-Host ""

$passRate = if ($tests.Total -gt 0) { [math]::Round(($tests.Passed / $tests.Total) * 100, 1) } else { 0 }
Write-Host "  Pass Rate: $passRate%" -ForegroundColor $(if ($passRate -ge 80) { "Green" } elseif ($passRate -ge 60) { "Yellow" } else { "Red" })
Write-Host ""

if ($tests.Failed -eq 0 -and $tests.Total -gt 0) {
    Write-Host "🎉 ALL TESTS PASSED!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Your Pitch Sense app is working correctly!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Start Flutter: cd flutter_front && flutter run -d chrome" -ForegroundColor White
    Write-Host "  2. Open app and test signup/login" -ForegroundColor White
    Write-Host "  3. Explore all 5 screens" -ForegroundColor White
    Write-Host ""
} elseif ($tests.Failed -gt 0) {
    Write-Host "⚠️  SOME TESTS FAILED" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Please check the failed tests above and:" -ForegroundColor Yellow
    
    if (-not $backendRunning) {
        Write-Host "  • Start the backend: cd backend && npm run start:dev" -ForegroundColor White
    }
    
    if ($tests.Failed -gt 5) {
        Write-Host "  • Check that all dependencies are installed" -ForegroundColor White
    }
    Write-Host ""
} else {
    Write-Host "⚠️  NO TESTS RAN" -ForegroundColor Yellow
    Write-Host "Please ensure the project is set up correctly" -ForegroundColor Yellow
    Write-Host ""
}

Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
