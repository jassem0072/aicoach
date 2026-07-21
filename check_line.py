import sys
with open(sys.argv[1], 'rb') as f:
    data = f.read()
lines = data.split(b'\n')
line = lines[353]
print(f"Line 354 bytes: {line!r}")
print(f"Length: {len(line)}")
for i, b in enumerate(line):
    ch = chr(b) if 32 <= b < 127 else '?'
    print(f"  {i}: 0x{b:02x} ({ch})")
