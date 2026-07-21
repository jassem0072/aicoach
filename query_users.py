import sqlite3
conn = sqlite3.connect('C:\\Users\\USER\\AiCoach\\backend\\pitch_sense.db')
cursor = conn.execute('SELECT id, email, password FROM users')
rows = cursor.fetchall()
for row in rows:
    print(row)
conn.close()
