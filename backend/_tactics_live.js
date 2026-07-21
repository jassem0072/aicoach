const jwt = require('jsonwebtoken');
const http = require('http');
const secret = 'your-super-secret-jwt-key-change-in-production';
const uid = '4ab02614-c562-443d-a341-a9d74b15e55e';
const token = jwt.sign({ email: 't@t.com', sub: uid }, secret, { expiresIn: '1h' });

function get(path, cb) {
  const req = http.request(
    { host: 'localhost', port: 3000, path, headers: { Authorization: 'Bearer ' + token } },
    (res) => {
      let b = '';
      res.on('data', (d) => (b += d));
      res.on('end', () => cb(res.statusCode, b));
    }
  );
  req.on('error', (e) => cb('ERR', e.message));
  req.end();
}

get('/coach/tactics-board', (code, body) => {
  console.log('TACTICS-BOARD', code);
  console.log('body:', body.slice(0, 500));
});
