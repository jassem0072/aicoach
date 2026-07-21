import sqlite3
c = sqlite3.connect(r'C:\Users\USER\AiCoach\backend\pitch_sense.db')
cur = c.cursor()
print("=== columns of users ===")
cur.execute("PRAGMA table_info(users)")
for r in cur.fetchall():
    print(r)
print("=== test user row ===")
cur.execute("SELECT id,email,password FROM users WHERE email LIKE '%trim%'")
for r in cur.fetchall():
    print(r[0], r[1], 'pw_len=', len(r[2]) if r[2] else 0)
