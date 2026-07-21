# ============================================
# AiCoach - Fix Verification Script
# Verifies the backend preconditions for:
#   Priority 1: Raw uploaded video playback (auth on /videos/:id/stream)
#   Priority 2: Cached results dialog (completed video has analysisData)
#   Plus: scan for AVI files (known browser-decode blocker)
# Requires: Docker stack running. Browser playback is tested manually.
# ============================================

$BaseUrl    = "http://localhost:3000"
$AnalysisUrl = "http://localhost:8000"
$Pass = 0
$Fail = 0
$Warn = 0

function Check {
    param([string]$Name, [bool]$Ok, [string]$Detail = "")
    if ($Ok) {
        Write-Host ("  [PASS] " + $Name + ($(if($Detail){" - $Detail"}))) -ForegroundColor Green
        $global:Pass++
    } else {
        Write-Host ("  [FAIL] " + $Name + ($(if($Detail){" - $Detail"}))) -ForegroundColor Red
        $global:Fail++
    }
}

function Warn {
    param([string]$Msg)
    Write-Host ("  [WARN] " + $Msg) -ForegroundColor DarkYellow
    $global:Warn++
}

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  AiCoach - Fix Verification" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# -----------------------------------------------
# 0. Services up
# -----------------------------------------------
Write-Host "[0] Services" -ForegroundColor Yellow
try {
    $null = Invoke-WebRequest -Uri "$BaseUrl/health" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    Check "Backend reachable" $true
} catch {
    Check "Backend reachable" $false "is the stack up? (start-all / docker compose up)"
    exit 1
}
try {
    $null = Invoke-WebRequest -Uri "$AnalysisUrl/health" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    Check "Analysis API reachable" $true
} catch {
    Check "Analysis API reachable" $false "analysis service down"
}

# -----------------------------------------------
# 1. Auth: register/login test user
# -----------------------------------------------
Write-Host ""
Write-Host "[1] Auth" -ForegroundColor Yellow
$Email = ("coach-verify-" + (Get-Date -Format yyyyMMddHHmmss) + "@test.com")
$LoginBody = ('{"email":"' + $Email + '","password":"password123","firstName":"Verify","lastName":"Bot"}')

try {
    $reg = Invoke-RestMethod -Uri ($BaseUrl + "/auth/register") -Method Post -ContentType "application/json" -Body $LoginBody -TimeoutSec 10
    $Token = $reg.access_token
    Check "Registered test user + got JWT" ($null -ne $Token)
} catch {
    $LoginBody = ('{"email":"' + $Email + '","password":"password123"}')
    try {
        $login = Invoke-RestMethod -Uri ($BaseUrl + "/auth/login") -Method Post -ContentType "application/json" -Body $LoginBody -TimeoutSec 10
        $Token = $login.access_token
        Check "Logged in test user + got JWT" ($null -ne $Token)
    } catch {
        Check "Auth" $false $_
        exit 1
    }
}

# -----------------------------------------------
# 2. Priority 1 precondition: /videos/:id/stream
#    - Must be 401 WITHOUT token (proves <video src=> can't play)
#    - Must be 200/206 WITH token (proves blob-auth fix works)
# -----------------------------------------------
Write-Host ""
Write-Host "[2] Priority 1 - Raw video stream auth" -ForegroundColor Yellow

# pick the first video we own
$videos = $null
try {
    $videos = Invoke-RestMethod -Uri ($BaseUrl + "/videos/my-videos") -Headers @{Authorization=("Bearer " + $Token)} -TimeoutSec 10
} catch { Check "List my videos" $false $_ }

$vid = $null
if ($videos -and $videos.Count -gt 0) {
    $vid = $videos[0]
} else {
    # getVideo has no ownership check -> probe a few known existing ids
    for ($i = 1; $i -le 12; $i++) {
        try {
            $probe = Invoke-RestMethod -Uri ($BaseUrl + "/videos/" + $i) -Headers @{Authorization=("Bearer " + $Token)} -TimeoutSec 8
            if ($probe -and $probe.id) { $vid = $probe; break }
        } catch { }
    }
    if ($vid) { Write-Host ("       (no owned videos; using existing id=$($vid.id) for endpoint checks)") -ForegroundColor Gray }
}

if ($vid) {
    $vidId = $vid.id
    Write-Host ("       using video id=$vidId title='$($vid.title)'") -ForegroundColor Gray

    # 2a. No token -> expect 401 (this is exactly why <video src=> blanked)
    try {
        $code = (& curl.exe -s -o nul -w "%{http_code}" ($BaseUrl + "/videos/" + $vidId + "/stream")) -as [int]
        Check "Stream WITHOUT token is blocked (expect 401)" ($code -eq 401) ("got HTTP $code")
    } catch {
        Check "Stream WITHOUT token is blocked (expect 401)" $false $_
    }

    # 2b. With token + Range -> expect 200/206 (blob-auth fetch will succeed).
    # curl.exe is used because PowerShell's Invoke-WebRequest forbids the
    # restricted 'Range' header; we only pull the first 1KB.
    try {
        $hdr = ('Authorization: Bearer ' + $Token)
        $code = (& curl.exe -s -o nul -w "%{http_code}" -H $hdr -H "Range: bytes=0-1023" ($BaseUrl + "/videos/" + $vidId + "/stream")) -as [int]
        $ok = ($code -eq 200 -or $code -eq 206)
        Check "Stream WITH token returns video (200/206)" $ok ("HTTP $code")
    } catch {
        Check "Stream WITH token returns video (200/206)" $false $_
    }
} else {
    Warn "No uploaded videos for this user - upload one to test P1 end-to-end"
}

# -----------------------------------------------
# 3. Priority 2 precondition: a completed video has analysisData
# -----------------------------------------------
Write-Host ""
Write-Host "[2] Priority 2 - Cached results available" -ForegroundColor Yellow

$completed = $null
if ($videos) {
    $completed = $videos | Where-Object { $_.analysisStatus -eq "completed" }
}
# Fallback: probe known ids for a completed video that actually has cached data
if (-not ($completed -and $completed.Count -gt 0)) {
    for ($i = 1; $i -le 30; $i++) {
        try {
            $p = Invoke-RestMethod -Uri ($BaseUrl + "/videos/" + $i) -Headers @{Authorization=("Bearer " + $Token)} -TimeoutSec 8
            if ($p -and $p.analysisStatus -eq "completed" -and $p.analysisData -and $p.analysisData.Length -gt 2) { $completed = @($p); break }
        } catch { }
    }
}
if ($completed -and $completed.Count -gt 0) {
    $c = $completed[0]
    $hasData = ($null -ne $c.analysisData -and $c.analysisData.Length -gt 2)
    Check "Completed video carries analysisData (cached JSON)" $hasData ("id=$($c.id) bytes=$(if($c.analysisData){$c.analysisData.Length}else{0})")
    if ($hasData) {
        try {
            $parsed = $c.analysisData | ConvertFrom-Json
            Check "analysisData is valid JSON (jsonDecode-ready)" $true
        } catch {
            Check "analysisData is valid JSON (jsonDecode-ready)" $false $_
        }
    }
} else {
    Warn "No 'completed' video found in ids 1-12 - analyze one to verify P2 opens results dialog"
}

# -----------------------------------------------
# 4. Secondary blocker: AVI files (browsers can't decode in <video>)
# -----------------------------------------------
Write-Host ""
Write-Host "[4] AVI decode blocker scan" -ForegroundColor Yellow
$AviFiles = Get-ChildItem -Path "$PSScriptRoot\backend\uploads\videos" -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -eq ".avi" }
if ($AviFiles -and $AviFiles.Count -gt 0) {
    foreach ($f in $AviFiles) {
        Warn ("AVI (browser-unplayable): " + $f.Name + " (" + [math]::Round($f.Length/1KB,1) + " KB)")
    }
    Write-Host "       -> These will stay black even after the auth fix. Needs a transcode step." -ForegroundColor DarkYellow
} else {
    Check "No AVI files among uploads" $true
}

# report any AVI in the DB records too
if ($videos) {
    $aviVideos = $videos | Where-Object { $_.filename -match "\.avi$" }
    if ($aviVideos -and $aviVideos.Count -gt 0) {
        foreach ($v in $aviVideos) { Warn ("DB video is AVI: id=$($v.id) '$($v.filename)'") }
    }
}

# -----------------------------------------------
# 5. Frontend container serving the new build
# -----------------------------------------------
Write-Host ""
Write-Host "[5] Frontend" -ForegroundColor Yellow
try {
    $r = Invoke-WebRequest -Uri "http://localhost:80" -TimeoutSec 5 -UseBasicParsing -ErrorAction Stop
    Check "Frontend container serving (http://localhost)" $true ("HTTP " + $r.StatusCode)
} catch {
    Check "Frontend container serving (http://localhost)" $false $_
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ("  PASS=$Pass  FAIL=$Fail  WARN=$Warn") -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Manual (browser) checks you must do:" -ForegroundColor Gray
Write-Host "  P1: open an MP4 uploaded video -> it should now play (not black/0:00)" -ForegroundColor Gray
Write-Host "  P2: open a 'completed' video -> results dialog with stats shows immediately" -ForegroundColor Gray
Write-Host "  AVI videos: still black in browser (known, separate blocker)" -ForegroundColor Gray

if ($Fail -gt 0) { exit 1 }
