# ============================================
# Concurrency test for the Python analysis queue.
# Fires TWO rapid /analyze requests (bypassing the backend guard) and proves
# the single-worker queue runs them SERIALLY (no concurrent CUDA use).
# ============================================

$AnalysisUrl = "http://localhost:8000"
# Small test clip already on disk in the analysis container's mount.
$VidPath = "/app/uploads/videos/video-1784078530606-239455779.avi"
$Body1 = ('{"video_path":"' + $VidPath + '","video_id":99001,"use_stubs":false}')
$Body2 = ('{"video_path":"' + $VidPath + '","video_id":99002,"use_stubs":false}')

$Headers = @{"Content-Type" = "application/json"}

$t1 = Join-Path $env:TEMP "conc_t1.txt"
$t2 = Join-Path $env:TEMP "conc_t2.txt"

Write-Host "Firing two RAPID /analyze requests (concurrent background jobs)..." -ForegroundColor Yellow

$script = { param($url, $body, $headers) Invoke-RestMethod -Method Post -Uri $url -Headers $headers -Body $body }

# Start-Job runs each in a separate runspace immediately -> concurrent requests.
$j1 = Start-Job -ScriptBlock $script -ArgumentList (($AnalysisUrl + "/analyze"), $Body1, $Headers)
$j2 = Start-Job -ScriptBlock $script -ArgumentList (($AnalysisUrl + "/analyze"), $Body2, $Headers)

# Give them a moment to both land, then collect results.
Start-Sleep -Seconds 2
$r1 = Receive-Job -Job $j1 -Wait -AutoRemoveJob
$r2 = Receive-Job -Job $j2 -Wait -AutoRemoveJob

Write-Host ("  Response 1: " + ($r1 | ConvertTo-Json -Compress))
Write-Host ("  Response 2: " + ($r2 | ConvertTo-Json -Compress))

$jid1 = $r1.job_id
$jid2 = $r2.job_id
Write-Host ("  Job 1: $jid1   Job 2: $jid2") -ForegroundColor Cyan

Write-Host ""
Write-Host "Polling /jobs to observe serial (not concurrent) execution..." -ForegroundColor Yellow
$seenConcurrent = $false
$everProcessing = @{}
for ($i = 0; $i -lt 30; $i++) {
    $jobs = curl.exe -s ($AnalysisUrl + "/jobs") | ConvertFrom-Json
    $proc = @($jobs | Where-Object { $_.status -eq "processing" })
    $queued = @($jobs | Where-Object { $_.status -eq "queued" })
    $failed = @($jobs | Where-Object { $_.status -eq "failed" })
    $completed = @($jobs | Where-Object { $_.status -eq "completed" })

    # KEY ASSERTION: at no point should TWO jobs be 'processing' at once.
    if ($proc.Count -ge 2) { $seenConcurrent = $true }

    $line = ("  [" + ("{0:D2}" -f $i) + "s] processing=" + $proc.Count + " queued=" + $queued.Count + " completed=" + $completed.Count + " failed=" + $failed.Count)
    Write-Host $line -ForegroundColor $(if($proc.Count -ge 2){"Red"}else{"Gray"})

    $cudaErr = $jobs | Where-Object { $_.message -match "CUDA error" }
    if ($cudaErr) { Write-Host ("  CUDA ERROR DETECTED: " + ($cudaErr.message)) -ForegroundColor Red }

    if ($completed.Count -ge 2 -or $failed.Count -ge 2) { break }
    Start-Sleep -Seconds 1
}

Write-Host ""
if ($seenConcurrent) {
    Write-Host "  [FAIL] Two jobs were processing CONCURRENTLY -> CUDA corruption risk remains!" -ForegroundColor Red
    exit 1
} else {
    Write-Host "  [PASS] Never more than one job processing at once -> GPU serialized safely." -ForegroundColor Green
}
$cuda = curl.exe -s ($AnalysisUrl + "/jobs") | ConvertFrom-Json | Where-Object { $_.message -match "CUDA error" }
if ($cuda) {
    Write-Host "  [FAIL] A CUDA error occurred during the run." -ForegroundColor Red
    exit 1
} else {
    Write-Host "  [PASS] No CUDA error during concurrent-request test." -ForegroundColor Green
}
