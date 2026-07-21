# ============================================
# Tactics Board two-team validation against the
# REAL running backend (localhost:3000) for aa@gmail.com
# ============================================

$BaseUrl = "http://localhost:3000"
$Email = "aa@gmail.com"
$Password = "123456789"

$ErrorActionPreference = "Stop"

function Write-Step($msg) { Write-Host "`n[STEP] $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  ✅ $msg" -ForegroundColor Green }
function Write-Bad($msg)  { Write-Host "  ❌ $msg" -ForegroundColor Red }
function Write-Warn($msg) { Write-Host "  ⚠️  $msg" -ForegroundColor DarkYellow }

$problems = @()

# 1. Services reachable
Write-Step "Checking backend is up"
try {
    $null = Invoke-WebRequest -Uri "$BaseUrl" -Method Get -TimeoutSec 5 -ErrorAction SilentlyContinue
    Write-Ok "Backend responding on $BaseUrl"
} catch {
    if ($_.Exception.Response -ne $null) { Write-Ok "Backend responding on $BaseUrl" }
    else { Write-Bad "Backend NOT reachable"; exit 1 }
}

# 2. Login
Write-Step "Logging in as $Email"
try {
    $login = Invoke-RestMethod -Uri "$BaseUrl/auth/login" -Method Post `
        -ContentType "application/json" `
        -Body (@{email=$Email;password=$Password} | ConvertTo-Json) -TimeoutSec 10
    $Token = $login.access_token
    $UserId = $login.user.id
    Write-Ok "Login OK (userId=$UserId, token len=$($Token.Length))"
} catch {
    Write-Bad "Login failed: $($_.Exception.Message)"
    exit 1
}
$Headers = @{ "Authorization" = "Bearer $Token" }

# 3. Read both teams
Write-Step "Reading tactics boards for both teams (per-user, per-team)"
$b1 = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=1" -Headers $Headers -TimeoutSec 10
$b2 = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=2" -Headers $Headers -TimeoutSec 10
Write-Ok "Team1: formation=$($b1.formation), positions=$($b1.positions.Count)"
Write-Ok "Team2: formation=$($b2.formation), positions=$($b2.positions.Count)"

if ([string]::IsNullOrEmpty($b1.formation)) { $problems += "Team1 missing formation"; Write-Bad "Team1 formation empty" } else { Write-Ok "Team1 formation present" }
if ([string]::IsNullOrEmpty($b2.formation)) { $problems += "Team2 missing formation"; Write-Bad "Team2 formation empty" } else { Write-Ok "Team2 formation present" }
if ($b1.positions.Count -eq 0) { $problems += "Team1 has 0 positions"; Write-Bad "Team1 positions empty" } else { Write-Ok "Team1 positions present" }
if ($b2.positions.Count -eq 0) { $problems += "Team2 has 0 positions"; Write-Bad "Team2 positions empty" } else { Write-Ok "Team2 positions present" }

# 4. Own team must defend BOTTOM goal (GK near bottom => y high), opponent mirrored (GK near top => y low)
Write-Step "Validating mirror placement (own GK bottom, opponent GK top)"
$gk1 = $b1.positions | Where-Object { $_.role -eq 'GK' } | Select-Object -First 1
$gk2 = $b2.positions | Where-Object { $_.role -eq 'GK' } | Select-Object -First 1
Write-Ok "Team1 GK y=$($gk1.y) (expect ~0.9x, bottom)"
Write-Ok "Team2 GK y=$($gk2.y) (expect ~0.0x, top)"
if ($gk1.y -lt 0.5) { $problems += "Team1 GK not at bottom"; Write-Bad "Team1 GK should be near bottom (y>0.5)" } else { Write-Ok "Team1 GK at bottom" }
if ($gk2.y -gt 0.5) { $problems += "Team2 GK not at top"; Write-Bad "Team2 GK should be near top (y<0.5)" } else { Write-Ok "Team2 GK at top" }

# 5. Simulate dragging the OPPONENT marker (team 2) and confirm it persists + does NOT touch team 1
Write-Step "Simulating opponent-marker drag → persist to team 2 only"
$newGk2 = @{ role='GK'; x=0.55; y=0.12 }
$save2 = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board" -Method Post `
    -ContentType "application/json" -Headers $Headers `
    -Body (@{ positions=@($newGk2); formation=$b2.formation; team=2 } | ConvertTo-Json -Compress) -TimeoutSec 10
Write-Ok "Saved team2 (formation=$($save2.formation))"
$rb2 = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=2" -Headers $Headers -TimeoutSec 10
$gk2b = $rb2.positions | Where-Object { $_.role -eq 'GK' } | Select-Object -First 1
if ([math]::Abs($gk2b.y - 0.12) -lt 0.001) { Write-Ok "Team2 GK persisted at dragged y=0.12" } else { $problems += "Team2 drag did not persist"; Write-Bad "Team2 GK y=$($gk2b.y) expected 0.12" }
$b1after = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=1" -Headers $Headers -TimeoutSec 10
if ($b1after.formation -eq $b1.formation -and $b1after.positions.Count -eq $b1.positions.Count) { Write-Ok "Team1 untouched after team2 drag" } else { $problems += "Team1 changed when dragging team2"; Write-Bad "Team1 was modified by team2 drag" }

# 6. Simulate dragging the OWN-TEAM marker (team 1) and confirm it persists + does NOT touch team 2
Write-Step "Simulating own-team-marker drag → persist to team 1 only"
$newGk1 = @{ role='GK'; x=0.45; y=0.90 }
$null = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board" -Method Post `
    -ContentType "application/json" -Headers $Headers `
    -Body (@{ positions=@($newGk1); formation=$b1.formation; team=1 } | ConvertTo-Json -Compress) -TimeoutSec 10
$rb1 = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=1" -Headers $Headers -TimeoutSec 10
$gk1b = $rb1.positions | Where-Object { $_.role -eq 'GK' } | Select-Object -First 1
if ([math]::Abs($gk1b.x - 0.45) -lt 0.001) { Write-Ok "Team1 GK persisted at dragged x=0.45" } else { $problems += "Team1 drag did not persist"; Write-Bad "Team1 GK x=$($gk1b.x) expected 0.45" }
$b2after = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=2" -Headers $Headers -TimeoutSec 10
if ([math]::Abs($b2after.positions[0].y - 0.12) -lt 0.001) { Write-Ok "Team2 untouched after team1 drag" } else { $problems += "Team2 changed when dragging team1"; Write-Bad "Team2 moved after team1 drag" }

# 7. Change opponent FORMATION (team 2) and confirm it persists without altering team 1 formation
Write-Step "Changing opponent formation (team 2) persists independently"
$null = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board" -Method Post `
    -ContentType "application/json" -Headers $Headers `
    -Body (@{ positions=@(@{role='GK';x=0.5;y=0.07}); formation='3-5-2'; team=2 } | ConvertTo-Json -Compress) -TimeoutSec 10
$rb2f = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=2" -Headers $Headers -TimeoutSec 10
if ($rb2f.formation -eq '3-5-2') { Write-Ok "Team2 formation changed to 3-5-2 and persisted" } else { $problems += "Team2 formation change failed"; Write-Bad "Team2 formation=$($rb2f.formation) expected 3-5-2" }
$b1f = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board?team=1" -Headers $Headers -TimeoutSec 10
if ($b1f.formation -eq $b1.formation) { Write-Ok "Team1 formation unchanged ($($b1f.formation))" } else { $problems += "Team1 formation changed with team2"; Write-Bad "Team1 formation=$($b1f.formation)" }

# 8. Restore clean state for aa@gmail.com (mirrored defaults, original formations)
Write-Step "Restoring clean mirrored state for both teams"
function Mirror($pos) { @{ role=$pos.role; x=$pos.x; y=(1.0 - $pos.y) } }

$own433 = @(
  @{role='GK';x=0.5;y=0.93},@{role='LB';x=0.15;y=0.73},@{role='LCB';x=0.35;y=0.76},
  @{role='RCB';x=0.65;y=0.76},@{role='RB';x=0.85;y=0.73},@{role='LM';x=0.25;y=0.5},
  @{role='CM';x=0.5;y=0.5},@{role='RM';x=0.75;y=0.5},@{role='LW';x=0.15;y=0.22},
  @{role='ST';x=0.5;y=0.15},@{role='RW';x=0.85;y=0.22}
)
$opp442 = @(
  @{role='GK';x=0.5;y=0.07},@{role='LB';x=0.15;y=0.27},@{role='LCB';x=0.35;y=0.24},
  @{role='RCB';x=0.65;y=0.24},@{role='RB';x=0.85;y=0.27},@{role='LM';x=0.15;y=0.5},
  @{role='CM';x=0.35;y=0.5},@{role='CM';x=0.65;y=0.5},@{role='RM';x=0.85;y=0.5},
  @{role='ST';x=0.35;y=0.85},@{role='ST';x=0.65;y=0.85}
)
$null = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board" -Method Post `
    -ContentType "application/json" -Headers $Headers `
    -Body (@{ positions=$own433; formation='4-3-3'; team=1 } | ConvertTo-Json -Compress) -TimeoutSec 10
$null = Invoke-RestMethod -Uri "$BaseUrl/coach/tactics-board" -Method Post `
    -ContentType "application/json" -Headers $Headers `
    -Body (@{ positions=$opp442; formation='4-4-2'; team=2 } | ConvertTo-Json -Compress) -TimeoutSec 10
Write-Ok "Restored team1=4-3-3, team2=4-4-2 with mirrored opponent positions"

# Summary
Write-Host "`n============================================" -ForegroundColor Cyan
if ($problems.Count -eq 0) {
    Write-Host "  ✅ ALL CHECKS PASSED — no problems found" -ForegroundColor Green
} else {
    Write-Host "  ❌ PROBLEMS FOUND ($($problems.Count)):" -ForegroundColor Red
    $problems | ForEach-Object { Write-Host "   - $_" -ForegroundColor Red }
}
Write-Host "============================================" -ForegroundColor Cyan
exit $problems.Count
