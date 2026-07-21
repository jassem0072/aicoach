const { chromium } = require('playwright');
const fs = require('fs');

(async () => {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
  const page = await context.newPage();

  await page.goto('http://localhost:8080');
  await page.waitForTimeout(3000);
  await page.screenshot({ path: 'screenshot-login.png', fullPage: true });

  // Print page HTML to find selectors
  const html = await page.content();
  fs.writeFileSync('login-page.html', html);

  await browser.close();
  console.log('Login page screenshot and HTML saved!');
})();
