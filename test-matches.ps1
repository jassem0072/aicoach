$BaseUrl = "http://localhost:3000"
$Email = "aa@gmail.com"
$Password = "123456789"

Write-Host "Logging in as $Email ..." -ForegroundColor Yellow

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
    Write-Host "  ✅ Login successful! Token: $($Token.Substring(0, [Math]::Min(20, $Token.Length)))..." -ForegroundColor Green

    $Headers = @{
        "Authorization" = "Bearer $Token"
    }

    Write-Host ""
    Write-Host "Testing match endpoints..." -ForegroundColor Yellow

    # Test 1: /matches/next-favorite
    Write-Host ""
    Write-Host "[1] GET /matches/next-favorite" -ForegroundColor Cyan
    try {
        $result = Invoke-RestMethod -Uri "$BaseUrl/matches/next-favorite" -Method Get -Headers $Headers -TimeoutSec 10
        if ($null -eq $result -or $result -eq '') {
            Write-Host "  ✅ No next favorite match (null/empty)" -ForegroundColor Green
        } else {
            Write-Host "  Response:" -ForegroundColor Gray
            $result | ConvertTo-Json -Depth 5 | Write-Host
        }
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "  ❌ Status: $statusCode - $_" -ForegroundColor Red
    }

    # Test 2: /matches/live
    Write-Host ""
    Write-Host "[2] GET /matches/live" -ForegroundColor Cyan
    try {
        $result = Invoke-RestMethod -Uri "$BaseUrl/matches/live" -Method Get -Headers $Headers -TimeoutSec 10
        if ($null -eq $result) {
            Write-Host "  ✅ No live favorite match (null response)" -ForegroundColor Green
        } else {
            Write-Host "  homeTeam: $($result.homeTeam)" -ForegroundColor White
            Write-Host "  awayTeam: $($result.awayTeam)" -ForegroundColor White
            Write-Host "  league: $($result.league)" -ForegroundColor White
            Write-Host "  isLive: $($result.isLive)" -ForegroundColor White
            Write-Host "  fullName: $($result.homeTeamFull) vs $($result.awayTeamFull)" -ForegroundColor White
        }
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "  ❌ Status: $statusCode - $_" -ForegroundColor Red
    }

    # Test 3: /matches/upcoming
    Write-Host ""
    Write-Host "[3] GET /matches/upcoming" -ForegroundColor Cyan
    try {
        $result = Invoke-RestMethod -Uri "$BaseUrl/matches/upcoming" -Method Get -TimeoutSec 10
        Write-Host "  Count: $($result.Count)" -ForegroundColor Gray
        if ($result.Count -gt 0) {
            foreach ($match in $result) {
                Write-Host "  - $($match.homeTeam) vs $($match.awayTeam) | $($match.league)" -ForegroundColor White
            }
        } else {
            Write-Host "  ✅ No upcoming matches (empty array)" -ForegroundColor Green
        }
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "  ❌ Status: $statusCode - $_" -ForegroundColor Red
    }

    # Test 4: /matches/last-results
    Write-Host ""
    Write-Host "[4] GET /matches/last-results" -ForegroundColor Cyan
    try {
        $result = Invoke-RestMethod -Uri "$BaseUrl/matches/last-results" -Method Get -Headers $Headers -TimeoutSec 10
        Write-Host "  Count: $($result.Count)" -ForegroundColor Gray
        if ($result.Count -gt 0) {
            foreach ($match in $result) {
                Write-Host "  - $($match.homeTeam) $($match.homeScore) - $($match.awayScore) $($match.awayTeam) | $($match.league) | result: $($match.result)" -ForegroundColor White
            }
        } else {
            Write-Host "  ✅ No last results (empty array)" -ForegroundColor Green
        }
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "  ❌ Status: $statusCode - $_" -ForegroundColor Red
    }

    # Test 5: /matches/detail/:id
    Write-Host ""
    Write-Host "[5] GET /matches/detail/1" -ForegroundColor Cyan
    try {
        $result = Invoke-RestMethod -Uri "$BaseUrl/matches/detail/1" -Method Get -TimeoutSec 10
        Write-Host "  home: $($result.teams.home.name)" -ForegroundColor White
        Write-Host "  away: $($result.teams.away.name)" -ForegroundColor White
    } catch {
        $statusCode = $_.Exception.Response.StatusCode.value__
        Write-Host "  ❌ Status: $statusCode - $_" -ForegroundColor Red
    }

    Write-Host ""
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  Match Endpoint Tests Complete" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan

} catch {
    Write-Host "  ❌ Login failed: $_" -ForegroundColor Red
    exit 1
}
