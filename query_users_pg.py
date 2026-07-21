import psycopg2
conn = psycopg2.connect(host="localhost", database="pitch_sense", user="postgres", port="5432")
cursor = conn.cursor()
cursor.execute("SELECT id, email, \"firstName\", \"lastName\" FROM users ORDER BY createdat DESC LIMIT 10")
rows = cursor.fetchall()
for row in rows:
    print(row)
conn.close()
