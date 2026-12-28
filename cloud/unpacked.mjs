// Шаги 4–5 с сайта руками, на английском: страница расширений, режим разработчика, «Load unpacked», окно выбора папки,
// вставка пути из буфера (его туда положил установщик). Аргументы: программа браузера, папка расширения.
import puppeteer from "puppeteer-core";
import { execSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const [exe, folder] = process.argv.slice(2);
const MAC = process.platform === "darwin";
const out = path.resolve("out");
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const sh = (c) => { try { return execSync(c, { encoding: "utf8", timeout: 15000, stdio: ["ignore", "pipe", "pipe"] }).trim(); } catch (e) { return "ERR " + String(e.stderr || e.message).trim().slice(0, 200); } };
const shot = (name) => sh(MAC ? `screencapture -x "${out}/${name}.png"` : `import -window root "${out}/${name}.png"`);
const press = (mac, linux) => { const r = sh(MAC ? `osascript -e 'tell application "System Events" to ${mac}'` : `xdotool key ${linux}`); if (r) console.log("       нажатие:", r); };

const browser = await puppeteer.launch({
  executablePath: exe, headless: false, pipe: true, userDataDir: fs.mkdtempSync(path.join(os.tmpdir(), "p-")), defaultViewport: null,
  ignoreDefaultArgs: ["--disable-extensions"],
  args: ["--no-first-run", "--no-default-browser-check", "--window-size=1200,800", "--window-position=20,40", ...(MAC ? [] : ["--no-sandbox"])],
});
const page = (await browser.pages())[0];
await page.goto("chrome://extensions");
await wait(1500);
await page.evaluate(() => document.querySelector("extensions-manager").shadowRoot.querySelector("extensions-toolbar").shadowRoot.querySelector("#devMode").click());
await wait(1000);
const at = await page.evaluate(() => { const b = document.querySelector("extensions-manager").shadowRoot.querySelector("extensions-toolbar").shadowRoot.querySelector("#loadUnpacked").getBoundingClientRect(); return [b.x + b.width / 2, b.y + b.height / 2]; });
await page.mouse.click(...at);
await wait(4000);
shot("folder-1");
press('keystroke "g" using {command down, shift down}', "ctrl+l");
await wait(1500);
press('keystroke "v" using command down', "ctrl+v");
await wait(1500);
shot("folder-2");
press("key code 36", "Return");
await wait(2000);
shot("folder-3");
const names = () => page.evaluate(() => [...document.querySelector("extensions-manager").shadowRoot.querySelector("extensions-item-list").shadowRoot.querySelectorAll("extensions-item")].map((x) => x.shadowRoot.querySelector("#name").textContent.trim()));
let list = await names();
if (!list.length) { press("key code 36", "Return"); await wait(3000); list = await names(); }
shot("folder-4");
console.log((list.includes("Sprout Saver") ? "ок     " : "ОШИБКА ") + "расширение подключено руками через окно выбора папки: " + JSON.stringify(list), "| путь:", folder);
await browser.close();
process.exit(list.includes("Sprout Saver") ? 0 : 1);
