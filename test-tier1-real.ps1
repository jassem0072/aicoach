$Base = "http://localhost:3000"
$Email = ("t2r-" + (Get-Date -Format yyyyMMddHHmmss) + "@t.com")
$B = ('{"email":"' + $Email + '","password":"password123","firstName":"t","lastName":"2r"}')
$r = Invoke-RestMethod -Uri ($Base + "/auth/register") -Method Post -ContentType "application/json" -Body $B
$Tok = $r.access_token
$H = @{ Authorization = ("Bearer " + $Tok) }

$Vid = "C:\Users\USER\AiCoach\backend\uploads\videos\neymar_test.mp4"
Write-Host "Uploading neymar_test.mp4 (real footage)..." -ForegroundColor Yellow
$up = curl.exe -s -X POST ($Base + "/videos/upload") -H ("Authorization: Bearer " + $Tok) -F ("video=@" + $Vid) -F "title=Tier1 Real" -F "description=real"
$vidId = ($up | ConvertFrom-Json).video.id
Write-Host ("Uploaded id=" + $vidId)

Write-Host "Analyzing (this may take several minutes on GPU)..." -ForegroundColor Yellow
$an = Invoke-RestMethod -Uri ($Base + "/videos/" + $vidId + "/analyze") -Method Post -Headers $H -TimeoutSec 20
Write-Host ("Job=" + $an.jobId)

Write-Host "Polling (up to 10 min)..." -ForegroundColor Yellow
$status = $null
for ($k = 0; $k -lt 600; $k++) {
  $s = Invoke-RestMethod -Uri ($Base + "/videos/" + $vidId + "/analysis-status") -Headers $H
  $status = $s.status
  if ($k % 15 -eq 0) { Write-Host ("  [$k s] status=$status prog=" + $s.progress) -ForegroundColor Gray }
  if ($status -eq "completed" -or $status -eq "failed") { break }
  Start-Sleep -Seconds 1
}
Write-Host ("Status=" + $status)

if ($status -eq "completed") {
  $list = Invoke-RestMethod -Uri ($Base + "/videos/my-videos") -Headers $H
  $item = $list | Where-Object { $_.id -eq $vidId }
  $ad = $item.analysisData | ConvertFrom-Json
  Write-Host "=== Tier 1 on REAL footage ===" -ForegroundColor Cyan
  Write-Host ("heatmapTeam1 base64 len: " + $(if($ad.heatmapTeam1){$ad.heatmapTeam1.Length}else"MISSING"))
  Write-Host ("possessionByZone: " + ($ad.possessionByZone | ConvertTo-Json -Compress))
  Write-Host ("formations team1 players: " + $ad.formations["1"].Count + ", team2 players: " + $ad.formations["2"].Count)
  if ($ad.formations["1"].Count -gt 0) { Write-Host ("  sample team1: " + ($ad.formations["1"][0] | ConvertTo-Json -Compress)) }
  if ($ad.heatmapTeam1 -and $ad.possessionByZone -and $ad.formations["1"].Count -gt 0) {
    Write-Host "[PASS] Tier 1 fields populated on real footage." -ForegroundColor Green
  } else {
    Write-Host "[CHECK] Some Tier 1 fields still empty on real footage." -ForegroundColor Yellow
  }
}
