$TestVideoDir = "$PSScriptRoot\football_analysis-main\input_videos"
$TestVideo = $null

if (Test-Path $TestVideoDir) {
    $videoFiles = Get-ChildItem $TestVideoDir -File | Where-Object { $_.Extension -match '\.(mp4|avi|mov|webm)$' }
    if ($videoFiles.Count -gt 0) {
        $TestVideo = $videoFiles[0].FullName
        Write-Host "  📹 Found test video: $($videoFiles[0].Name)" -ForegroundColor Gray
    }
}
