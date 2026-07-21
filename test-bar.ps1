$pct = 100
$msg = "done"
$barLen = 40
$filled = [math]::Floor($pct / 100 * $barLen)
$empty = $barLen - $filled
$bar = ("█" * $filled) + ("░" * $empty)
Write-Host "`r  [$bar] $pct% - $msg" -NoNewline -ForegroundColor Cyan
Write-Host ""
Write-Host "  4. Click on the uploaded video" -ForegroundColor Gray
