$lines = Get-Content 'C:\Users\USER\AiCoach\test-e2e.ps1'
$targetLine = $lines[353]
Write-Host "Line 354: [$targetLine]"
Write-Host "Length: $($targetLine.Length)"
$bytes = [System.Text.Encoding]::UTF8.GetBytes($targetLine)
Write-Host "Byte count: $($bytes.Length)"
for ($i=0; $i -lt $bytes.Length; $i++) {
    Write-Host ("{0}: 0x{1:X2} '{2}'" -f $i, $bytes[$i], [char]$bytes[$i])
}
