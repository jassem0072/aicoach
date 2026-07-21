const { Client } = require('pg');
const client = new Client({
  host: '172.18.0.3',
  port: 5432,
  database: 'pitch_sense',
  user: 'postgres',
});
client.connect();
client.query('UPDATE videos SET analysisStatus = $1 WHERE id = $2', ['completed', 5], (err, res) => {
  if (err) console.error(err);
  else console.log('Updated:', res.rowCount);
  client.end();
});
