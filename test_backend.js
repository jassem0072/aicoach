const http = require('http');

function testEndpoint(path, label) {
  return new Promise((resolve) => {
    http.get(`http://localhost:3000${path}`, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        console.log(`\n=== ${label} ===`);
        console.log(`Status: ${res.statusCode}`);
        console.log(`Body: ${data.substring(0, 300)}`);
        resolve({ status: res.statusCode, body: data });
      });
    }).on('error', (e) => {
      console.error(`ERROR ${label}: ${e.message}`);
      resolve({ status: 0, error: e.message });
    });
  });
}

async function runTests() {
  console.log('Testing PitchSense Backend...\n');
  
  await testEndpoint('/teams/search?q=real+madrid', 'Search: real madrid');
  await testEndpoint('/teams/search?q=psg', 'Search: psg');
  await testEndpoint('/teams/search?q=liverpool', 'Search: liverpool');
  await testEndpoint('/teams/search?q=barca', 'Search: barca');
  await testEndpoint('/teams/search?q=tunisia', 'Search: tunisia');
  
  await testEndpoint('/teams/541', 'Team detail: Real Madrid (541)');
  await testEndpoint('/teams/33', 'Team detail: Man Utd (33)');
  await testEndpoint('/teams/980', 'Team detail: ES Tunis (980)');
  
  await testEndpoint('/teams/541/squad', 'Squad: Real Madrid');
  await testEndpoint('/teams/33/squad', 'Squad: Man Utd');
  
  await testEndpoint('/teams/541/fixtures', 'Fixtures: Real Madrid');
  await testEndpoint('/teams/33/fixtures', 'Fixtures: Man Utd');
  
  await testEndpoint('/matches/detail/1', 'Match detail: mock live (1)');
  await testEndpoint('/matches/detail/2', 'Match detail: mock upcoming 1 (2)');
  await testEndpoint('/matches/detail/3', 'Match detail: mock upcoming 2 (3)');
  
  console.log('\n=== Tests Complete ===');
}

runTests();
