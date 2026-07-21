$r = @{ totalFrames = 100; resolution = "640x480"; durationSeconds = 3; fps = 24; totalPlayers = 6; ballControl = @{ team1 = 55; team2 = 45 }; outputVideo = "output.avi" }
Write-Host "  ║ Total Frames:  $($r.totalFrames.ToString().PadLeft(20)) ║" -ForegroundColor White
Write-Host "  4. Click on the uploaded video" -ForegroundColor Gray
