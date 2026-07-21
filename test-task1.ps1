$Base = "http://localhost:3000"
$Email = ("t1-" + (Get-Date -Format yyyyMMddHHmmss) + "@t.com")
$B = ('{"email":"' + $Email + '","password":"password123","firstName":"t","lastName":"1"}')
$r = Invoke-RestMethod -Uri ($Base + "/auth/register") -Method Post -ContentType "application/json" -Body $B
$Tok = $r.access_token
$H = @{ Authorization = ("Bearer " + $Tok) }

Write-Host "=== GET /videos/22 (single, includes analysisData) ==="
$v = Invoke-RestMethod -Uri ($Base + "/videos/22") -Headers $H
Write-Host ("analysisStatus=" + $v.analysisStatus)
if ($v.analysisData) {
  Write-Host ("analysisData present: YES, length=" + $v.analysisData.Length)
} else {
  Write-Host "analysisData present: NO/null"
}

Write-Host "=== GET /videos/my-videos (list DTO) ==="
$list = Invoke-RestMethod -Uri ($Base + "/videos/my-videos") -Headers $H
$hasField = $false
foreach ($item in $list) {
  if ($item.PSObject.Properties.Name -contains "analysisData") { $hasField = $true }
}
Write-Host ("list items=" + $list.Count + ", any item exposes analysisData field: " + $(if($hasField){"YES"}else{"NO (DTO omits it)"}))
