with open(r'C:\Users\USER\AiCoach\test-corners.ps1', 'rb') as f:
    data1 = f.read()
with open(r'C:\Users\USER\AiCoach\test-corners4.ps1', 'rb') as f:
    data2 = f.read()
print(f'test-corners.ps1 length: {len(data1)}')
print(f'test-corners4.ps1 length: {len(data2)}')
line1 = data2.split(b'\n')[0]
print(f'test-corners.ps1: {data1!r}')
print(f'test-corners4.ps1 line 1: {line1!r}')
if data1 == line1:
    print('EXACT MATCH')
else:
    print('DIFFERENT')
    for i, (a, b) in enumerate(zip(data1, line1)):
        if a != b:
            print(f'  First diff at byte {i}: {a!r} vs {b!r}')
            break
