import sys

with open(sys.argv[1], 'rb') as f:
    data = f.read()

lines = data.split(b'\n')

in_herestring = False
in_singlequote = False
in_doublequote = False
in_comment = False
escape_next = False

for i, line in enumerate(lines):
    line_num = i + 1
    j = 0
    while j < len(line):
        b = line[j]
        
        if in_comment:
            if b == ord('\n'):
                in_comment = False
            j += 1
            continue
            
        if escape_next:
            escape_next = False
            j += 1
            continue
            
        if b == ord('`'):
            escape_next = True
            j += 1
            continue
            
        if in_herestring:
            if b == ord('"'):
                if j + 1 < len(line) and line[j+1] == ord('@'):
                    in_herestring = False
                    j += 2
                    continue
            j += 1
            continue
            
        if in_singlequote:
            if b == ord("'"):
                if j + 1 < len(line) and line[j+1] == ord("'"):
                    j += 2
                    continue
                in_singlequote = False
            j += 1
            continue
            
        if in_doublequote:
            if b == ord('"'):
                in_doublequote = False
            j += 1
            continue
            
        # Not in any string
        if b == ord('#') and (j == 0 or line[j-1] in b' \t'):
            in_comment = True
            j += 1
            continue
            
        if b == ord("'"):
            in_singlequote = True
            j += 1
            continue
            
        if b == ord('"'):
            in_doublequote = True
            j += 1
            continue
            
        if b == ord('@'):
            if j + 1 < len(line) and line[j+1] == ord('"'):
                in_herestring = True
                j += 2
                continue
            if j + 1 < len(line) and line[j+1] == ord("'"):
                in_singlequote = True
                j += 2
                continue
                
        j += 1

print(f"In here-string at end: {in_herestring}")
print(f"In single-quote at end: {in_singlequote}")
print(f"In double-quote at end: {in_doublequote}")
print(f"In comment at end: {in_comment}")
