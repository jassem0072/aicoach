import sqlite3
conn = sqlite3.connect('C:\\Users\\USER\\AiCoach\\backend\\pitch_sense.db')
cursor = conn.execute('SELECT id, title, uploadedBy, analysisStatus, processingStatus, length(analysisData) as analysisDataLen FROM videos ORDER BY uploadedAt DESC')
rows = cursor.fetchall()
for row in rows:
    print(row)
conn.close()
