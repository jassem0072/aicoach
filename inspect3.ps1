$lines = Get-Content 'C:\Users\USER\AiCoach\test-e2e.ps1'
Write-Host "Total lines: $($lines.Count)"
for ($i=350; $i -lt [Math]::Min(360, $lines.Count); $i++) {
    $line = $lines[$i]
    Write-Host ("Line {0}: [{1}]" -f ($i+1), $line)
}
