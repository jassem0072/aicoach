$Base = "http://localhost:3000"
$Email = ("t2-" + (Get-Date -Format yyyyMMddHHmmss) + "@t.com")
$B = ('{"email":"' + $Email + '","password":"password123","firstName":"t","lastName":"2"}')
$r = Invoke-RestMethod -Uri ($Base + "/auth/register") -Method Post -ContentType "application/json" -Body $B
$Tok = $r.access_token
$H = @{ Authorization = ("Bearer " + $Tok) }

$Vid = "C:\Users\USER\AiCoach\backend\uploads\videos\video-1783972565426-368201660.avi"
Write-Host "Uploading small AVI..." -ForegroundColor Yellow
$up = curl.exe -s -X POST ($Base + "/videos/upload") -H ("Authorization: Bearer " + $Tok) -F ("video=@" + $Vid) -F "title=Tier1 Verify" -F "description=small"
$vidId = ($up | ConvertFrom-Json).video.id
Write-Host ("Uploaded id=" + $vidId)

Write-Host "Analyzing..." -ForegroundColor Yellow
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
Write-Host ("Status=" + $status)

$list = Invoke-RestMethod -Uri ($Base + "/videos/my-videos") -Headers $H
$item = $list | Where-Object { $_.id -eq $vidId }
$ad = $item.analysisData | ConvertFrom-Json
Write-Host "=== Tier 1 fields ===" -ForegroundColor Cyan
Write-Host ("heatmapTeam1 base64 len: " + $(if($ad.heatmapTeam1){$ad.heatmapTeam1.Length}else"MISSING"))
Write-Host ("heatmapTeam2 base64 len: " + $(if($ad.heatmapTeam2){$ad.heatmapTeam2.Length}else"MISSING"))
Write-Host ("heatmapTeam1File: " + $ad.heatmapTeam1File)
Write-Host ("possessionByZone: " + ($ad.possessionByZone | ConvertTo-Json -Compress))
Write-Host ("formations team1 players: " + $ad.formations["1"].Count + ", team2 players: " + $ad.formations["2"].Count)
if ($ad.formations["1"].Count -gt 0) { Write-Host ("  sample team1 formation point: " + ($ad.formations["1"][0] | ConvertTo-Json -Compress)) }

# Confirm the heatmap PNG file exists on disk
$p1 = "C:\Users\USER\AiCoach\backend\uploads\analyzed\" + $ad.heatmapTeam1File
if (Test-Path $p1) { Write-Host ("[PASS] heatmap PNG on disk: " + (Get-Item $p1).Length + " bytes") -ForegroundColor Green } else { Write-Host ("[FAIL] heatmap PNG missing: " + $p1) -ForegroundColor Red }

if ($ad.heatmapTeam1 -and $ad.possessionByZone -and $ad.formations) {
  Write-Host "[PASS] Tier 1 backend analytics present in result JSON." -ForegroundColor Green
} else {
  Write-Host "[FAIL] Tier 1 fields missing from result." -ForegroundColor Red
}
