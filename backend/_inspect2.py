import sqlite3, json
c = sqlite3.connect('pitch_sense.db')
row = c.execute("SELECT id, title, analysisStatus, analysisData FROM videos WHERE id=3").fetchone()
print("VIDEO 3:", row[0], row[1], row[2])
ad = row[3]
if ad:
    try:
        d = json.loads(ad)
        print("top keys:", list(d.keys()))
        print("has formations:", 'formations' in d)
        print("has ballControl:", 'ballControl' in d)
        if 'formations' in d:
            print("formations keys:", list(d['formations'].keys()) if isinstance(d['formations'], dict) else type(d['formations']))
        # pretty print a trimmed version
        print(json.dumps({k: (v if k != 'heatmap' else '<heatmap>') for k, v in d.items()}, indent=2)[:2500])
    except Exception as e:
        print("parse error", e, str(ad)[:300])
else:
    print("no analysisData")
c.close()
