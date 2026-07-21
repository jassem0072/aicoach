import subprocess
for count in [5, 10, 15, 20, 25, 30, 35, 38, 40]:
    content = 'Write-Host "  ╔' + '═' * count + '╗" -ForegroundColor Cyan\n'
    with open(r'C:\Users\USER\AiCoach\test-box-lf.ps1', 'w', encoding='utf-8', newline='\n') as f:
        f.write(content)
    result = subprocess.run(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', r'C:\Users\USER\AiCoach\test-box-lf.ps1'], capture_output=True)
    status = 'OK' if result.returncode == 0 else 'FAIL'
    print(f'{count} chars (LF): {status}')
