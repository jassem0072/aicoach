import sqlite3
conn = sqlite3.connect('C:\\Users\\USER\\AiCoach\\backend\\pitch_sense.db')
cursor = conn.execute('SELECT userId, formation, positions FROM coach_tactics_board')
rows = cursor.fetchall()
for row in rows:
    print('userId:', row[0])
    print('formation:', row[1])
    print('positions count:', len(row[2]) if row[2] else 0)
    print('positions:', row[2])
    print('---')
conn.close()
