$r = @{ durationSeconds = 3; ballControl = @{ team1 = 55; team2 = 45 } }
Write-Host "  ║ Duration:      $("$($r.durationSeconds)s".PadLeft(20)) ║" -ForegroundColor White
Write-Host "  ║ Team 1: $("$($r.ballControl.team1)%".PadLeft(28)) ║" -ForegroundColor White
Write-Host "  4. Click on the uploaded video" -ForegroundColor Gray
