// Headless screenshots with the installed Chrome. Usage: node shots.mjs <phase-dir> <spec.json>
// spec.json: [{ "file": "02-argocd.png", "url": "...", "login": {...}, "waitFor": "text", "fullPage": false }]
import { createRequire } from "node:module";
import fs from "node:fs";
const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT_CORE ?? "playwright-core");
const [outDir, specFile] = process.argv.slice(2);
const spec = JSON.parse(fs.readFileSync(specFile, "utf8"));
const exe = ["C:/Program Files/Google/Chrome/Application/chrome.exe", "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"].find(fs.existsSync);
const browser = await chromium.launch({ executablePath: exe, headless: true });
const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
for (const s of spec) {
  await page.goto(s.url, { waitUntil: "domcontentloaded", timeout: 60000 });
  if (s.login) {
    await page.fill(s.login.user, "admin");
    await page.fill(s.login.pass, process.env.ARGOCD_PASSWORD ?? "");
    await page.click(s.login.submit);
    await page.waitForLoadState("networkidle").catch(() => {});
    if (s.login.then) await page.goto(s.login.then, { waitUntil: "domcontentloaded" });
  }
  if (s.waitFor) await page.getByText(s.waitFor, { exact: false }).first().waitFor({ timeout: 45000 }).catch(() => console.error("wait failed:", s.file));
  await page.waitForTimeout(s.settleMs ?? 4000);
  await page.screenshot({ path: `${outDir}/${s.file}`, fullPage: !!s.fullPage });
  console.log("saved", s.file);
}
await browser.close();
