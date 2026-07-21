import sys
with open(sys.argv[1], 'rb') as f:
    data = f.read()
positions = [i for i, b in enumerate(data) if b == ord('"')]
print(f"Total double quotes: {len(positions)}")
for i, pos in enumerate(positions):
    if 940 <= pos <= 980 or 1400 <= pos <= 1440:
        start = max(0, pos-20)
        end = min(len(data), pos+20)
        print(f"  {i+1}. pos {pos}: {data[start:end]!r}")
