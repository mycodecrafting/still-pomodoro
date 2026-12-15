import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { chromium } from "playwright";
import { preview } from "vite";

const server = await preview({ base: "/still/", preview: { port: 0 } });
let browser;
try {
  browser = await chromium.launch({ channel: "chrome" });
  const page = await browser.newPage({ reducedMotion: "reduce" });
  await page.clock.install();
  await page.goto(server.resolvedUrls.local[0]);
  await page.waitForSelector(".digits");
  await page.evaluate(() => Promise.all(Array.from(document.images, image => image.decode())));
  await page.evaluate(() => document.fonts.ready);
  for (const width of [320, 390, 768, 1024, 1440]) {
    await page.setViewportSize({ width, height: 900 });
    assert.equal(await page.evaluate(() => document.documentElement.scrollWidth), width);
    for (const edge of ["right", "bottom", "left", "top"]) {
      await page.click("#edges [data-edge=" + edge + "]");
      const display = await page.locator(".display").boundingBox();
      const timer = await page.locator("#timer").boundingBox();
      assert(timer.x >= display.x - 1 && timer.y >= display.y - 1);
      assert(timer.x + timer.width <= display.x + display.width + 1);
      assert(timer.y + timer.height <= display.y + display.height + 1);
    }
  }
  await page.click(".play");
  await page.mouse.move(0, 0);
  await page.clock.fastForward(6000);
  assert(await page.locator("#timer.folded").count());
  await page.hover("#timer");
  await page.click(".play");
  const time = () => page.textContent(".digits");
  assert.match(await time(), /^24:/);
  await page.click("#reset");
  assert.equal(await time(), "25:00");
  await page.click("#skip");
  assert.equal(await time(), "05:00");
  for (let i = 1; i <= 4; i++) {
    await page.click("#skip");
    await page.click(".play");
    await page.clock.fastForward(1501000);
    assert.equal(await time(), i === 4 ? "15:00" : "05:00");
  }
  await page.focus(".play");
  await page.keyboard.press("Space");
  await page.clock.fastForward(6000);
  assert(await page.isVisible(".play[aria-label='Pause timer']"));
  assert.equal(await page.locator("#timer.folded").count(), 0);
  await page.keyboard.press("Space");
  await page.click("header [aria-haspopup=dialog]");
  assert(await page.isVisible("dialog"));
  const [download] = await Promise.all([
    page.waitForEvent("download"),
    page.click("dialog a[download]")
  ]);
  assert.deepEqual(await readFile(await download.path()), await readFile("public/Still.zip"));
  await page.keyboard.press("Escape");
  assert(!await page.isVisible("dialog"));

  await page.click('nav a[href="#how"]');
  assert.equal(await page.locator("#how article").count(), 3);
  await page.click('nav a[href="#faq"]');
  await page.click("#faq details:first-child summary");
  for (const section of ["#faq", "footer", ".intro"]) {
    await page.click(section + " [aria-haspopup=dialog]");
    assert(await page.isVisible("dialog"));
    await page.click("dialog [aria-label=Close]");
  }
} finally {
  await Promise.all([browser?.close(), server.close()]);
}
