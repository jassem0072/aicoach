const sqlite3 = require('sqlite3');
const db = new sqlite3.Database('pitch_sense.db');
db.get('SELECT id, title, filepath, filename FROM videos WHERE id = 6', (e, r) => {
  if (e) { console.log('ERR', e.message); db.close(); return; }
  console.log(JSON.stringify(r));
  db.close();
});
