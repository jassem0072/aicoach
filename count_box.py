with open(r'C:\Users\USER\AiCoach\test-e2e.ps1', 'rb') as f:
    data = f.read()
lines = data.split(b'\n')
line = lines[294]
matches = line.count(b'\xe2\x95\x90')
print(f'Number of U+2550 on line 295: {matches}')
# Also count total multi-byte chars
mb = 0
for b in line:
    if b >= 0x80:
        mb += 1
print(f'Total non-ASCII bytes: {mb}')
