const jwt = require('jsonwebtoken');
const http = require('http');
const token = jwt.sign({ email: 'j@j.com', sub: '1807d42f-bee5-4c1f-94e0-eb6a275124dd' }, 'supersecretkey123', { expiresIn: '1h' });
const req = http.request(
  { host: 'localhost', port: 3000, path: '/videos/my-videos', headers: { Authorization: 'Bearer ' + token } },
  (res) => {
    let b = '';
    res.on('data', (d) => (b += d));
    res.on('end', () => {
      console.log('STATUS', res.statusCode);
      console.log(b.slice(0, 600));
    });
  }
);
req.end();
