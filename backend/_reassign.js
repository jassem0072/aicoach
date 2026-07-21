const sqlite3 = require('sqlite3');
const db = new sqlite3.Database('pitch_sense.db');
const fs = require('fs');
const uid = fs.readFileSync('_uid.txt', 'ascii').trim();
const token = fs.readFileSync('_token.txt', 'ascii').trim();
db.run('UPDATE videos SET uploadedBy = ? WHERE id = 6', [uid], function (e) {
  if (e) { console.log('ERR', e.message); db.close(); return; }
  console.log('Reassigned video 6 to', uid, 'rows=', this.changes);
  db.close();
});
