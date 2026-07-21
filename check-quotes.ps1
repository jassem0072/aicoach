$lines = Get-Content 'C:\Users\USER\AiCoach\test-e2e.ps1'
for ($i=0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    $inString = $false
    $escape = $false
    $quoteChar = $null
    $inSubExpr = 0
    $inHereString = $false
    $hereStringType = $null
    
    # Simple check: count unescaped quotes
    $quoteCount = 0
    for ($j=0; $j -lt $line.Length; $j++) {
        $c = $line[$j]
        if ($c -eq '`') {
            $j++
        }
        elseif ($c -eq '"' -or $c -eq "'") {
            if (-not $inHereString) {
                $quoteCount++
            }
        }
    }
    
    # Check for here-strings
    if ($line -match '^\s*@"' -or $line -match "^\s*@'") {
        Write-Host ("Line {0}: HERE-STRING START: {1}" -f ($i+1), $line)
    }
    if ($line -match '^\s*"@' -or $line -match "^\s*'@") {
        Write-Host ("Line {0}: HERE-STRING END: {1}" -f ($i+1), $line)
    }
    
    # Check for odd number of non-here-string quotes
    if ($quoteCount % 2 -ne 0 -and $line -notmatch '^\s*@"' -and $line -notmatch "^\s*@'" -and $line -notmatch '^\s*"@' -and $line -notmatch "^\s*'@") {
        Write-Host ("Line {0}: ODD QUOTES ({1}): {2}" -f ($i+1), $quoteCount, $line)
    }
}
