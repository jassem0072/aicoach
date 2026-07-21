$Base = "http://localhost:3000"
$Email = ("t1e-" + (Get-Date -Format yyyyMMddHHmmss) + "@t.com")
$B = ('{"email":"' + $Email + '","password":"password123","firstName":"t","lastName":"1"}')
$r = Invoke-RestMethod -Uri ($Base + "/auth/register") -Method Post -ContentType "application/json" -Body $B
$Tok = $r.access_token
$H = @{ Authorization = ("Bearer " + $Tok) }

$Vid = "C:\Users\USER\AiCoach\backend\uploads\videos\video-1784078530606-239455779.avi"
Write-Host "Uploading small AVI..." -ForegroundColor Yellow
$up = curl.exe -s -X POST ($Base + "/videos/upload") -H ("Authorization: Bearer " + $Tok) -F ("video=@" + $Vid) -F "title=Task1 Verify" -F "description=small"
$upObj = $up | ConvertFrom-Json
$vidId = $upObj.video.id
Write-Host ("Uploaded video id=" + $vidId)

Write-Host "Triggering analysis..." -ForegroundColor Yellow
$an = Invoke-RestMethod -Uri ($Base + "/videos/" + $vidId + "/analyze") -Method Post -Headers $H -TimeoutSec 20
Write-Host ("Job=" + $an.jobId)

Write-Host "Polling..." -ForegroundColor Yellow
$status = $null
for ($k = 0; $k -lt 60; $k++) {
  $s = Invoke-RestMethod -Uri ($Base + "/videos/" + $vidId + "/analysis-status") -Headers $H
  $status = $s.status
  if ($status -eq "completed" -or $status -eq "failed") { break }
  Start-Sleep -Seconds 1
}
Write-Host ("Final status=" + $status)

Write-Host "=== CHECK: does my-videos list now include analysisData? ===" -ForegroundColor Yellow
$list = Invoke-RestMethod -Uri ($Base + "/videos/my-videos") -Headers $H
$item = $list | Where-Object { $_.id -eq $vidId }
if (-not $item) { Write-Host "video not found in list" ; exit 1 }
if ($item.analysisData -and $item.analysisData.Length -gt 2) {
  Write-Host ("[PASS] list item analysisStatus=" + $item.analysisStatus + " analysisDataLen=" + $item.analysisData.Length + " -> frontend guard will open results dialog immediately") -ForegroundColor Green
} else {
  Write-Host ("[FAIL] list item missing/empty analysisData") -ForegroundColor Red
}
