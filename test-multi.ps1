$Token = "dummy"
$Headers = @{ "Authorization" = "Bearer $Token" }

$state = "completed"
$status = @{
    progress = 100
    message = "done"
    status = "completed"
    result = @{
        totalFrames = 100
        resolution = "640x480"
        durationSeconds = 3
        fps = 24
        totalPlayers = 6
        ballControl = @{ team1 = 55; team2 = 45 }
        outputVideo = "output.avi"
        playerStats = @()
    }
}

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
            Write-Host "  4. Click on the uploaded video" -ForegroundColor Gray
        }
        break
    }
    
    Start-Sleep -Seconds 2
    $pollCount++
}

Write-Host "Done"
