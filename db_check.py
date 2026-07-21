import sqlite3
c = sqlite3.connect(r'C:\Users\USER\AiCoach\backend\pitch_sense.db')
cur = c.cursor()
print("=== USERS ===")
cur.execute("SELECT id,email FROM users")
for r in cur.fetchall():
    print(r)
print("=== VIDEOS (latest 12) ===")
cur.execute("SELECT id,title,uploadedBy,analysisStatus FROM videos ORDER BY id DESC LIMIT 12")
for r in cur.fetchall():
    print(r)
