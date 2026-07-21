const { chromium } = require('playwright');

(async () => {
  const browser = await chromium.launch({ headless: true });
  const context = await browser.newContext({ viewport: { width: 1280, height: 800 } });
  const page = await context.newPage();

  await page.goto('http://localhost:8080');
  await page.waitForTimeout(3000);

  // Login
  await page.fill('input[type="email"]', 'aa@gmail.com');
  await page.fill('input[type="password"]', '123456789');
  await page.click('button[type="submit"]');
  await page.waitForTimeout(3000);

  // Navigate to search
  await page.click('[aria-label="Search"]');
  await page.waitForTimeout(1000);

  // Type "tunisia esperance" with debounce
  await page.fill('input[type="text"]', 'tunisia esperance');
  await page.waitForTimeout(2000);

  // Check if ES Tunis is in results
  const content = await page.content();
  if (content.includes('ES Tunis')) {
    console.log('SUCCESS: ES Tunis found in search results');
  } else {
    console.log('FAIL: ES Tunis not found');
  }

  // Take screenshot
  await page.screenshot({ path: 'screenshot-search-tunisia.png', fullPage: true });
  console.log('Screenshot saved');

  await browser.close();
})();
