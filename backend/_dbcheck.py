import sqlite3
c = sqlite3.connect('pitch_sense.db')
cur = c.execute("SELECT id, analysisStatus, analysisJobId, analysisMessage FROM videos ORDER BY id")
for r in cur.fetchall():
    print(r)
print("=== columns ===")
cur2 = c.execute("PRAGMA table_info(videos)")
for r in cur2.fetchall():
    print(r[1], r[2])
