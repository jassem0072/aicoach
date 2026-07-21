with open(r'C:\Users\USER\AiCoach\test-corners4.ps1', 'rb') as f:
    data = f.read()
print(f'First 4 bytes: {data[:4]!r}')
print(f'Has BOM: {data[:3] == b"\xef\xbb\xbf"}')
lines = data.split(b'\n')
for i, line in enumerate(lines):
    print(f'Line {i+1} length: {len(line)}')
    if i >= 3:
        break
