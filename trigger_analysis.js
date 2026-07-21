const http = require('http');

function post(path, body, token) {
  return new Promise((resolve, reject) => {
    const data = JSON.stringify(body);
    const opts = {
      hostname: 'localhost',
      port: 3000,
      path: path,
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(data),
        ...(token ? { 'Authorization': 'Bearer ' + token } : {}),
      },
    };
    const req = http.request(opts, (res) => {
      let b = '';
      res.on('data', (c) => (b += c));
      res.on('end', () => {
        try {
          resolve({ status: res.statusCode, data: JSON.parse(b) });
        } catch {
          resolve({ status: res.statusCode, data: b });
        }
      });
    });
    req.on('error', reject);
    req.write(data);
    req.end();
  });
}

(async () => {
  const login = await post('/auth/login', {
    email: 'newtest_1784271043651@example.com',
    password: 'test123',
  });
  const token = login.data.access_token;
  console.log('Login status:', login.status);

  // Try to trigger analysis for video 8
  const result = await post('/videos/analyze/8', {}, token);
  console.log('Analyze status:', result.status);
  console.log('Analyze response:', result.data);
})();
