const { Client } = require('pg');

async function main() {
  const client = new Client({
    user: 'postgres',
    host: 'localhost',
    database: 'pitch_sense',
    password: 'postgres123',
    port: 5432,
  });

  await client.connect();
  
  const result = await client.query('SELECT "analysisData" FROM videos WHERE id = $1', [32]);
  
  if (result.rows.length > 0) {
    const data = JSON.parse(result.rows[0].analysisData);
    console.log(JSON.stringify(data, null, 2));
  }
  
  await client.end();
}

main().catch(console.error);
