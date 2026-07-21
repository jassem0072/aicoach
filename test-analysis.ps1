# ============================================================================
# AiCoach - Analysis Pipeline Test
# ----------------------------------------------------------------------------
# Standalone test for the Python Football Analysis service (port 8000).
# It will:
#   1. Auto-start the analysis API if it is not already running
#   2. Generate a small synthetic test video
#   3. Call /health, /analyze, and poll /status until completion
#   4. Verify the annotated output video was produced and is downloadable
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\test-analysis.ps1
#   powershell -ExecutionPolicy Bypass -File .\test-analysis.ps1 -UseStubs:$false
# ============================================================================

param(
    [string]$AnalysisUrl = "http://127.0.0.1:8000",
    [bool]$UseStubs = $true,
    [int]$TimeoutSeconds = 240
)

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
$AnalysisDir = Join-Path $Root "football_analysis-main"
$InputDir = Join-Path $AnalysisDir "input_videos"
$TestVideo = Join-Path $InputDir "pipeline_test.avi"

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  [OK]   $msg" -ForegroundColor Green }
function Write-Bad($msg)  { Write-Host "  [FAIL] $msg" -ForegroundColor Red }
function Write-Info($msg) { Write-Host "  $msg" -ForegroundColor Gray }

$startedByUs = $false
$proc = $null
$failures = 0

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  AiCoach - Analysis Pipeline Test" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# ----------------------------------------------------------------------------
# 1. Ensure the analysis service is running (auto-start if needed)
# ----------------------------------------------------------------------------
Write-Step "Checking analysis service at $AnalysisUrl"

function Test-Health {
    try {
        return Invoke-RestMethod -Uri "$AnalysisUrl/health" -Method Get -TimeoutSec 5
    } catch {
        return $null
    }
}

$health = Test-Health
if (-not $health) {
    Write-Info "Not running. Starting analysis API..."
    $proc = Start-Process -FilePath "py" `
        -ArgumentList "analysis_api.py" `
        -WorkingDirectory $AnalysisDir `
        -PassThru -WindowStyle Minimized
    $startedByUs = $true

    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 2
        $health = Test-Health
        if ($health) { break }
    }
}

if (-not $health) {
    Write-Bad "Analysis service did not come up. Start it manually:"
    Write-Info "cd football_analysis-main; py analysis_api.py"
    exit 1
}

Write-Ok "Service healthy"
Write-Info "model           : $($health.model)"
Write-Info "torch_available : $($health.torch_available)"
Write-Info "stub_mode       : $($health.stub_mode)"

if (-not $health.torch_available) {
    Write-Info "torch/ultralytics not installed -> forcing use_stubs=true"
    $UseStubs = $true
}

# ----------------------------------------------------------------------------
# 2. Generate a synthetic test video
# ----------------------------------------------------------------------------
Write-Step "Generating synthetic test video"

if (-not (Test-Path $InputDir)) { New-Item -ItemType Directory -Path $InputDir | Out-Null }

$py = @"
import cv2, numpy as np, os
p = r'''$TestVideo'''
fourcc = cv2.VideoWriter_fourcc(*'XVID')
out = cv2.VideoWriter(p, fourcc, 24, (640, 480))
for i in range(72):
    fr = np.zeros((480, 640, 3), dtype=np.uint8); fr[:] = (34, 139, 34)
    for j in range(6):
        x = int(100 + j*80 + np.sin(i/10 + j)*30)
        y = int(200 + np.cos(i/8 + j)*50)
        col = (0, 0, 255) if j < 3 else (255, 0, 0)
        cv2.circle(fr, (x, y), 15, col, -1)
    bx = int(320 + np.sin(i/5)*100); by = int(240 + np.cos(i/7)*80)
    cv2.circle(fr, (bx, by), 8, (255, 255, 255), -1)
    out.write(fr)
out.release()
print('OK', os.path.getsize(p))
"@

$genOut = $py | py - 2>&1
if (-not (Test-Path $TestVideo)) {
    Write-Bad "Could not create test video: $genOut"
    exit 1
}
Write-Ok "Created $((Get-Item $TestVideo).Name) ($([math]::Round((Get-Item $TestVideo).Length/1KB)) KB)"

# ----------------------------------------------------------------------------
# 3. Trigger analysis
# ----------------------------------------------------------------------------
Write-Step "Triggering analysis (use_stubs=$UseStubs)"

# Forward slashes to avoid JSON backslash-escape issues on Windows paths
$videoPathJson = $TestVideo -replace '\\', '/'
$body = @{
    video_path = $videoPathJson
    video_id   = 999
    use_stubs  = $UseStubs
} | ConvertTo-Json

try {
    $r = Invoke-RestMethod -Uri "$AnalysisUrl/analyze" -Method Post -ContentType "application/json" -Body $body -TimeoutSec 30
    $jobId = $r.job_id
    Write-Ok "Job started: $jobId"
} catch {
    Write-Bad "Analyze request failed: $_"
    exit 1
}

# ----------------------------------------------------------------------------
# 4. Poll for completion
# ----------------------------------------------------------------------------
Write-Step "Polling status"

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
$status = $null
while ((Get-Date) -lt $deadline) {
    try {
        $status = Invoke-RestMethod -Uri "$AnalysisUrl/status/$jobId" -Method Get -TimeoutSec 10
    } catch {
        Write-Info "poll error: $_"
        Start-Sleep -Seconds 2
        continue
    }

    $pct = [int]$status.progress
    $barLen = 30
    $filled = [math]::Floor($pct / 100 * $barLen)
    $bar = ("#" * $filled) + ("-" * ($barLen - $filled))
    Write-Host ("`r  [{0}] {1,3}%  {2}" -f $bar, $pct, $status.message) -NoNewline

    if ($status.status -eq "completed" -or $status.status -eq "failed") { break }
    Start-Sleep -Seconds 2
}
Write-Host ""

# ----------------------------------------------------------------------------
# 5. Validate results
# ----------------------------------------------------------------------------
Write-Step "Validating results"

if ($status.status -ne "completed") {
    Write-Bad "Analysis did not complete. Final status: $($status.status) - $($status.message)"
    $failures++
} else {
    Write-Ok "Status = completed"

    $res = $status.result
    if (-not $res) {
        Write-Bad "No result object returned"
        $failures++
    } else {
        Write-Info "Output video : $($res.outputVideo)"
        Write-Info "Frames       : $($res.totalFrames)  ($($res.resolution) @ $($res.fps) fps)"
        Write-Info "Players      : $($res.totalPlayers) (T1=$($res.team1Players) T2=$($res.team2Players))"
        Write-Info "Ball control : T1=$($res.ballControl.team1)%  T2=$($res.ballControl.team2)%"

        # Check the annotated file actually exists on disk
        $outPath = Join-Path $AnalysisDir (Join-Path "output_videos" $res.outputVideo)
        if (Test-Path $outPath) {
            $sz = [math]::Round((Get-Item $outPath).Length / 1KB)
            Write-Ok "Annotated video exists: $($res.outputVideo) ($sz KB)"
        } else {
            Write-Bad "Annotated video file missing on disk: $outPath"
            $failures++
        }

        # Check it is downloadable via the API
        try {
            $dl = Invoke-WebRequest -Uri "$AnalysisUrl/output/$($res.outputVideo)" -Method Get -TimeoutSec 30
            if ($dl.StatusCode -eq 200 -and $dl.RawContentLength -gt 0) {
                Write-Ok "Output downloadable via /output ($([math]::Round($dl.RawContentLength/1KB)) KB)"
            } else {
                Write-Bad "Output download returned status $($dl.StatusCode)"
                $failures++
            }
        } catch {
            Write-Bad "Output download failed: $_"
            $failures++
        }
    }
}

# ----------------------------------------------------------------------------
# 6. Cleanup
# ----------------------------------------------------------------------------
Write-Step "Cleanup"
Remove-Item -LiteralPath $TestVideo -Force -ErrorAction SilentlyContinue
Write-Info "Removed test video"
if ($startedByUs -and $proc -and -not $proc.HasExited) {
    Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    Write-Info "Stopped analysis service we started"
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
if ($failures -eq 0) {
    Write-Host "  RESULT: ALL CHECKS PASSED" -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Cyan
    exit 0
} else {
    Write-Host "  RESULT: $failures CHECK(S) FAILED" -ForegroundColor Red
    Write-Host "============================================" -ForegroundColor Cyan
    exit 1
}
