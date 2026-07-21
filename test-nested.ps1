$p = @{ playerId = 1; team = 1; speed_kmh = 25.5; distance_m = 100.0 }
Write-Host "  $($p.playerId.ToString().PadRight(4)) T$($p.team.ToString().PadRight(5)) $($p.speed_kmh.ToString('N2').PadLeft(12)) $($p.distance_m.ToString('N2').PadLeft(12))" -ForegroundColor White
