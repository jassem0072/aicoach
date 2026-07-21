$maxPolls = 120
$pollCount = 0
$VideoId = "test"
$r = @{
    totalFrames = 100
    resolution = "1920x1080"
    durationSeconds = 90
    fps = 30
    totalPlayers = 22
    ballControl = @{ team1 = 55; team2 = 45 }
    outputVideo = "/path/to/video.mp4"
    playerStats = @(
        @{ playerId = 1; team = 1; speed_kmh = 25.5; distance_m = 1000.5 }
        @{ playerId = 2; team = 1; speed_kmh = 27.3; distance_m = 1100.2 }
    )
}

while ($pollCount -lt $maxPolls) {
    try {
        $pct = 100
        $msg = "Done"
        $state = "completed"
        $status = @{ progress = $pct; message = $msg; status = $state; result = $r }
        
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
    } catch {
        Write-Host ""
        Write-Host "  ⚠️  Poll error: $_" -ForegroundColor DarkYellow
        Start-Sleep -Seconds 3
        $pollCount++
    }
}

if ($pollCount -ge $maxPolls) {
    Write-Host ""
    Write-Host "  ⏱️  Timeout: Analysis still running after 4 minutes" -ForegroundColor DarkYellow
}
