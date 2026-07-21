with open(r'C:\Users\USER\AiCoach\test-e2e.ps1', 'rb') as f:
    data = f.read()
lines = data.split(b'\n')
line = lines[294]
print(f"Line 295 bytes: {line!r}")
print(f"Length: {len(line)}")
for i, b in enumerate(line):
    ch = chr(b) if 32 <= b < 127 else f'0x{b:02x}'
    print(f"  {i}: {ch}")
