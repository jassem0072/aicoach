import sqlite3
c = sqlite3.connect('pitch_sense.db')
try:
    for r in c.execute('SELECT id, email FROM users'):
        print(r)
except Exception as e:
    print("ERR", e)
