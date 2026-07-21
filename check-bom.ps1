$bytes = [System.IO.File]::ReadAllBytes('C:\Users\USER\AiCoach\test-e2e.ps1')
Write-Host "First 10 bytes:"
for ($i=0; $i -lt 10; $i++) {
    Write-Host ("{0}: 0x{1:X2}" -f $i, $bytes[$i])
}
Write-Host ""
Write-Host "Total bytes: $($bytes.Length)"
# Check for BOM
if ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    Write-Host "UTF-8 BOM found"
} else {
    Write-Host "No UTF-8 BOM"
}
