import sys
with open(sys.argv[1], 'rb') as f:
    data = f.read()
lines = data.split(b'\n')
line = lines[353]
# Show last 20 bytes of the line
print(f"Last 20 bytes: {line[-20:]!r}")
# Find the quote before -ForegroundColor
idx = line.rfind(b'"')
print(f"Last quote at index {idx}")
print(f"Context around last quote: {line[idx-5:idx+15]!r}")
# Check if there's anything weird between 'video' and '"'
video_idx = line.find(b'video')
if video_idx != -1:
    print(f"'video' at index {video_idx}")
    print(f"After 'video': {line[video_idx+5:video_idx+15]!r}")
