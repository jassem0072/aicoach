import sqlite3
c = sqlite3.connect('pitch_sense.db')
print("=== USERS ===")
for r in c.execute("SELECT id, email, firstName, lastName FROM users"):
    print(r)
print("=== VIDEOS ===")
for r in c.execute("SELECT id, title, analysisStatus, processingStatus, uploadedBy FROM videos"):
    print(r)
print("=== TACTICS BOARDS ===")
try:
    for r in c.execute("SELECT id, userId, formation, length(positions) FROM coach_tactics_board"):
        print(r)
except Exception as e:
    print("tactics board table error:", e)
c.close()
