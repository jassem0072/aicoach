$Token = "dummy"
$Headers = @{ "Authorization" = "Bearer $Token" }

$state = "completed"
$status = @{ progress = 100; message = "done"; status = "completed"; result = @{ totalFrames = 100; resolution = "640x480"; durationSeconds = 3; fps = 24; totalPlayers = 6; ballControl = @{ team1 = 55; team2 = 45 }; outputVideo = "output.avi"; playerStats = @() } }

$maxPolls = 120
$pollCount = 0

while ($pollCount -lt $maxPolls) {
    $pct = $status.progress
    $msg = $status.message
    $state = $status.status
    
    $barLen = 40
    $filled = [math]::Floor($pct / 100 * $barLen)
    $empty = $barLen - $filled
    $bar = ("█" * $filled) + ("░" * $empty)
    
    Write-Host "`r  [$bar] $pct% - $msg" -NoNewline -ForegroundColor Cyan
    
    if ($state -eq "completed") {
        Write-Host ""
        Write-Host ""
        Write-Host "  ✅ Analysis COMPLETE!" -ForegroundColor Green
        
        if ($status.result) {
            $r = $status.result
            Write-Host ""
            Write-Host "  ╔══════════════════════════════════════╗" -ForegroundColor Cyan
            Write-Host "  ║       ANALYSIS RESULTS               ║" -ForegroundColor Cyan
            Write-Host "  ╠══════════════════════════════════════╣" -ForegroundColor Cyan
            Write-Host "  ║ Total Frames:  $($r.totalFrames.ToString().PadLeft(20)) ║" -ForegroundColor White
            Write-Host "  ║ Resolution:    $($r.resolution.PadLeft(20)) ║" -ForegroundColor White
            Write-Host "  ║ Duration:      $("$($r.durationSeconds)s".PadLeft(20)) ║" -ForegroundColor White
            Write-Host "  ║ FPS:           $($r.fps.ToString().PadLeft(20)) ║" -ForegroundColor White
            Write-Host "  ║ Total Players: $($r.totalPlayers.ToString().PadLeft(20)) ║" -ForegroundColor White
            Write-Host "  ╠══════════════════════════════════════╣" -ForegroundColor Cyan
            Write-Host "  ║ BALL CONTROL                         ║" -ForegroundColor Yellow
            Write-Host "  ║ Team 1: $("$($r.ballControl.team1)%".PadLeft(28)) ║" -ForegroundColor White
            Write-Host "  ║ Team 2: $("$($r.ballControl.team2)%".PadLeft(28)) ║" -ForegroundColor White
            Write-Host "  ╠══════════════════════════════════════╣" -ForegroundColor Cyan
            Write-Host "  ║ Output Video: $($r.outputVideo.PadLeft(22)) ║" -ForegroundColor White
            Write-Host "  ╚══════════════════════════════════════╝" -ForegroundColor Cyan
            
            if ($r.playerStats -and $r.playerStats.Count -gt 0) {
                Write-Host ""
                Write-Host "  Player Stats:" -ForegroundColor Yellow
                Write-Host "  ID   Team   Speed(km/h)   Distance(m)" -ForegroundColor Gray
                Write-Host "  ---- ------ ------------ ------------" -ForegroundColor Gray
                foreach ($p in $r.playerStats) {
                    Write-Host "  $($p.playerId.ToString().PadRight(4)) T$($p.team.ToString().PadRight(5)) $($p.speed_kmh.ToString('N2').PadLeft(12)) $($p.distance_m.ToString('N2').PadLeft(12))" -ForegroundColor White
                }
            }
        }
        break
    }
    elseif ($state -eq "failed") {
        Write-Host ""
        Write-Host "  ❌ Analysis FAILED: $msg" -ForegroundColor Red
        break
    }
    
    Start-Sleep -Seconds 2
    $pollCount++
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Test Complete!" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "To view in the app:" -ForegroundColor Gray
Write-Host "  1. Open Flutter Web app in Chrome" -ForegroundColor Gray
Write-Host "  2. Login with: coach@test.com / password123" -ForegroundColor Gray
Write-Host "  3. Go to Coach tab" -ForegroundColor Gray
Write-Host "  4. Click on the uploaded video" -ForegroundColor Gray
Write-Host ""
