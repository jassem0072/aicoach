import sys
with open(sys.argv[1], 'rb') as f:
    data = f.read()
for marker in [b'@\"', b'\"@']:
    idx = data.find(marker)
    print(f"Found {marker!r} at position {idx}")
    if idx != -1:
        print(f"Context: {data[idx-10:idx+30]!r}")
        print()
