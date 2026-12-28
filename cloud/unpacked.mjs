// Шаги 4–5 с сайта руками, на английском: страница расширений, режим разработчика, «Load unpacked», окно выбора папки,
// вставка пути из буфера (его туда положил установщик). Аргументы: программа браузера, папка расширения,
// необязательно — другие клавиши для Linux через пробел (подобрать, какие работают).
import puppeteer from "puppeteer-core";
import { execSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const [exe, folder, keys] = process.argv.slice(2);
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
const names = () => page.evaluate(() => { const l = document.querySelector("extensions-manager").shadowRoot.querySelector("extensions-item-list"); return l ? [...l.shadowRoot.querySelectorAll("extensions-item")].map((x) => x.shadowRoot.querySelector("#name").textContent.trim()) : []; });
const all = MAC ? ['keystroke "g" using {command down, shift down}', 'keystroke "v" using command down', "key code 36", "key code 36"]
  : (keys || "alt+Home ctrl+l ctrl+v Return Return").split(" ");
let list = [];
for (const [i, k] of all.entries()) {
  press(k, k);
  await wait(1500);
  if (i === 1 || i === 2) shot("folder-" + (i + 1));
  if ((list = await names()).length) { console.log("       хватило нажатий:", all.slice(0, i + 1).join(", ")); break; }
}
shot("folder-4");
console.log((list.includes("Sprout Saver") ? "ок     " : "ОШИБКА ") + "расширение подключено руками через окно выбора папки: " + JSON.stringify(list), "| путь:", folder);
await browser.close();
process.exit(list.includes("Sprout Saver") ? 0 : 1);
