$errors = $null
[System.Management.Automation.Language.Parser]::ParseFile('C:\Users\USER\AiCoach\test-e2e.ps1', [ref]$null, [ref]$errors)
foreach ($err in $errors) {
    Write-Host ('Line {0}, Col {1}: {2}' -f $err.Extent.StartLineNumber, $err.Extent.StartColumnNumber, $err.Message)
}
