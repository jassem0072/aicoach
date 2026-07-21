$line = Get-Content 'C:\Users\USER\AiCoach\test-e2e.ps1' | Select-Object -Index 353
Write-Host "Line 354: [$line]"
Write-Host "Length: $($line.Length)"
for ($i=0; $i -lt $line.Length; $i++) {
    Write-Host ("{0}: U+{1:X4} {2}" -f $i, [int][char]$line[$i], $line[$i])
}
