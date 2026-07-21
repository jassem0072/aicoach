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
      res.on('end', () => cb(res.status_code || res.statusCode, b));
    }
  );
  req.on('error', (e) => cb('ERR', e.message));
  req.end();
}

get('/coach/insights', (code, body) => {
  console.log('INSIGHTS', code);
  try {
    const d = JSON.parse(body);
    console.log('hasData:', d.hasData, '| drills:', (d.drillRecommendations || []).length, '| roleEx:', (d.roleExercises || []).length);
    console.log('tacticalSummary:', JSON.stringify(d.tacticalSummary));
    if (d.drillRecommendations && d.drillRecommendations.length) console.log('FIRST DRILL:', JSON.stringify(d.drillRecommendations[0]).slice(0, 250));
    if (d.roleExercises && d.roleExercises.length) console.log('FIRST ROLEEX:', JSON.stringify(d.roleExercises[0]).slice(0, 250));
  } catch (e) { console.log('parse', body.slice(0, 300)); }
});
