# Backend end-to-end + 409 guard test
$Base = "http://localhost:3000"
$Email = ("be-" + (Get-Date -Format yyyyMMddHHmmss) + "@t.com")
$B = ('{"email":"' + $Email + '","password":"password123","firstName":"b","lastName":"e"}')
$r = Invoke-RestMethod -Uri ($Base + "/auth/register") -Method Post -ContentType "application/json" -Body $B
$Tok = $r.access_token
$H = @{ Authorization = ("Bearer " + $Tok) }

$avi = $null
for ($i = 1; $i -le 40; $i++) {
  try {
    $v = Invoke-RestMethod -Uri ($Base + "/videos/" + $i) -Headers $H -TimeoutSec 5
    if ($v.filename -match '\.avi$') { $avi = $i; break }
  } catch { }
}
Write-Host ("AVI video id = " + $avi) -ForegroundColor Cyan

if (-not $avi) { Write-Host "No AVI video found"; exit 1 }

$a = Invoke-RestMethod -Uri ($Base + "/videos/" + $avi + "/analyze") -Method Post -Headers $H -TimeoutSec 20
Write-Host ("First analyze -> job=" + $a.jobId) -ForegroundColor Green

Start-Sleep -Seconds 1
try {
  $a2 = Invoke-RestMethod -Uri ($Base + "/videos/" + $avi + "/analyze") -Method Post -Headers $H -TimeoutSec 20
  Write-Host ("Second analyze unexpectedly succeeded: " + ($a2 | ConvertTo-Json -Compress)) -ForegroundColor Red
} catch {
  $code = [int]($_.Exception.Response.StatusCode)
  Write-Host ("Second analyze -> HTTP $code (expected 409)" + $(if($code -eq 409){" [PASS]"}else{" [CHECK]"})) -ForegroundColor $(if($code -eq 409){"Green"}else{"Yellow"})
}

Write-Host "Polling analysis-status..." -ForegroundColor Yellow
$status = $null
for ($k = 0; $k -lt 60; $k++) {
  $s = Invoke-RestMethod -Uri ($Base + "/videos/" + $avi + "/analysis-status") -Headers $H
  $status = $s.status
  Write-Host ("  [" + $k + "s] status=" + $s.status + " progress=" + $s.progress) -ForegroundColor Gray
  if ($s.status -eq "completed" -or $s.status -eq "failed") { break }
  Start-Sleep -Seconds 1
}

if ($status -eq "completed") {
  Write-Host "  [PASS] Single analyze completed end-to-end via backend, no CUDA error." -ForegroundColor Green
} elseif ($status -eq "failed") {
  Write-Host "  [FAIL] Analyze failed: " + $s.message -ForegroundColor Red
} else {
  Write-Host "  [TIMEOUT] Analyze still " + $status -ForegroundColor Yellow
}
