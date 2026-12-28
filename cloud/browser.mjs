// Проверка в настоящем браузере на macOS и Linux (запускает test.yml на GitHub): расширение из установки, кнопка на видео,
// звук, пауза и отмена, «Показать в папке», закрытие браузера посреди загрузки. Снимки экрана — в папке out.
// Аргументы: программа браузера, папка его обычного профиля (туда установщик записал помощника), папка установки,
// deny — на Mac отказать в доступе к «Загрузкам» и проверить, что файл попал в «Фильмы».
import puppeteer from "puppeteer-core";
import { execFileSync, execSync } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";

const [exe, normal, root, deny] = process.argv.slice(2);
const MAC = process.platform === "darwin";
const out = path.resolve("out");
const ID = "bcidiahbaobcegpipddiaclahocmafgp";
const downloads = path.join(os.homedir(), "Downloads");
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
let failures = 0;
const check = (ok, text) => { if (!ok) failures++; console.log((ok ? "ок     " : "ОШИБКА ") + text); return ok; };
const sh = (c) => { try { return execSync(c, { encoding: "utf8", timeout: 15000, stdio: ["ignore", "pipe", "pipe"] }).trim(); } catch (e) { return "ERR " + String(e.stderr || e.message).trim().slice(0, 200); } };
const shot = (name) => sh(MAC ? `screencapture -x "${out}/${name}.png"` : `import -window root "${out}/${name}.png"`);
const files = () => { try { return fs.readdirSync(downloads); } catch { return []; } };
async function until(test, ms, step = 300) {
  for (const end = Date.now() + ms; Date.now() < end; await wait(step)) { const r = await test(); if (r) return r; }
  return null;
}

// Страница с видео; slow* отдаётся медленно
const clip = path.join(root, "tmp", "clip.mp4");
execFileSync(path.join(root, "bin", "ffmpeg"), ["-v", "error", "-y", "-f", "lavfi", "-i", "testsrc2=s=1280x720:d=10", "-f", "lavfi", "-i", "sine=d=10",
  "-c:v", "libx264", "-pix_fmt", "yuv420p", "-b:v", "3M", "-minrate", "3M", "-bufsize", "3M", "-x264-params", "nal-hrd=cbr", "-c:a", "aac", "-movflags", "+faststart", "-shortest", clip]);
const data = fs.readFileSync(clip);
fs.unlinkSync(clip);
const server = http.createServer(async (q, a) => {
  if (!q.url.endsWith(".mp4")) {
    a.setHeader("Content-Type", "text/html; charset=utf-8");
    return a.end(`<!doctype html><title>Урок ${q.url.slice(1)}. Композиция</title><body style="margin:40px;background:#fff"><video src="/${q.url.slice(1)}.mp4" width="800" height="450" controls muted></video>`);
  }
  const range = /bytes=(\d+)-(\d*)/.exec(q.headers.range || "");
  const from = range ? Number(range[1]) : 0, to = range && range[2] ? Math.min(Number(range[2]), data.length - 1) : data.length - 1;
  a.writeHead(range ? 206 : 200, { "Content-Type": "video/mp4", "Accept-Ranges": "bytes", "Content-Length": to - from + 1, ...(range && { "Content-Range": `bytes ${from}-${to}/${data.length}` }) });
  const slow = q.url.includes("slow");
  for (let i = from; i <= to; i += 100000) { a.write(data.subarray(i, Math.min(i + 100000, to + 1))); if (slow) await wait(200); }
  a.end();
}).listen(0, "127.0.0.1");
await wait(200);
const base = `http://127.0.0.1:${server.address().port}/`;

// Chrome не даёт управлять собой в обычном профиле — берём временный, а записи помощников показываем настоящие
const profile = fs.mkdtempSync(path.join(os.tmpdir(), "profile-"));
fs.symlinkSync(path.join(normal, "NativeMessagingHosts"), path.join(profile, "NativeMessagingHosts"));
const browser = await puppeteer.launch({
  executablePath: exe, headless: false, pipe: true, enableExtensions: true, userDataDir: profile, defaultViewport: null,
  args: ["--no-first-run", "--no-default-browser-check", "--window-size=1200,800", "--window-position=20,40", ...(MAC ? [] : ["--no-sandbox"])],
});
console.log(await browser.version());
const added = await browser.installExtension(path.join(root, "extension"));
check((added && added.id || added) === ID, "расширение подключилось из папки установки: " + (typeof added === "string" ? added : added && added.id));
const welcome = await until(async () => (await browser.pages()).find((p) => p.url().includes("welcome.html")), 10000);
check(!!welcome, "открылась страница подсказок");
const panel = await browser.newPage();
await panel.goto(`chrome-extension://${ID}/welcome.html`);
const ask = (m) => panel.evaluate((m) => chrome.runtime.sendMessage(m), m);
// Сервер GitHub иногда отвечает 503 — спрашиваем до трёх раз
let info;
for (let i = 0; i < 3 && !(info && info.latest); i++) { if (i) await wait(5000); const a = await ask({ update: "check" }); info = await panel.evaluate(async () => (await chrome.storage.local.get("update")).update) || a; }
check(info && info.latest, "помощник отвечает и видит версию на сайте: " + JSON.stringify(info));
console.log("       подсказка про обновление страницы:", await panel.evaluate(() => t("updateDone")));
shot("welcome");
// Состояние загрузок приходит в панель на странице; здесь слушаем то же самое
await panel.evaluate(() => { window.list = []; window.port = chrome.runtime.connect({ name: "panel" }); window.port.onMessage.addListener((l) => { window.list = l; }); });
const state = (name) => panel.evaluate((n) => { const d = window.list.findLast((x) => x.url.includes(n)); return d && { id: d.id, status: d.status, percent: d.percent, file: d.file, error: d.error }; }, name);
const reached = (name, test, ms = 40000) => until(async () => { const s = await state(name); return s && test(s) && s; }, ms);

// Кнопка на видео: настоящая мышь
const page = await browser.newPage();
await page.goto(base + "one");
await page.bringToFront();
const box = await page.evaluate(() => { const b = document.querySelector("video").getBoundingClientRect(); return { r: b.right, t: b.top, l: b.left }; });
await wait(1500);
await page.mouse.move(box.l + 200, box.t + 200);
await page.mouse.move(box.r - 60, box.t + 26, { steps: 5 });
await wait(400);
shot("button");
await page.mouse.click(box.r - 60, box.t + 26);
if (MAC) {
  // macOS спрашивает доступ к «Загрузкам» от имени помощника
  const osa = (js) => sh(`osascript -e 'tell application "System Events" to tell process "UserNotificationCenter" to ${js}'`);
  const asked = await until(() => { const t = osa("get value of every static text of window 1"); return !t.startsWith("ERR") && t; }, 12000, 1000);
  shot("permission");
  console.log("       запрос macOS:", asked, "| кнопки:", osa("get name of every button of window 1"));
  if (asked) for (const b of deny ? ["Don’t Allow", "Don\\u0027t Allow"] : ["Allow", "OK"]) if (!osa(`click button "${b}" of window 1`).startsWith("ERR")) break;
  await wait(500);
  shot("permission-after");
}
if (deny) {
  const d = await reached("/one", (x) => ["done", "error"].includes(x.status));
  check(d && d.status === "done" && String(d.file).includes("/Movies/Sprout Saver/") && fs.existsSync(d.file), "доступ запрещён — файл в «Фильмах»: " + JSON.stringify(d));
  if (d && d.id) { await ask({ reveal: d.id }); await wait(2000); shot("reveal-movies"); }
  await browser.close();
  console.log(fs.readFileSync(path.join(root, "host", "log.txt"), "utf8").slice(-900));
  process.exit(failures ? 1 : 0);
}
let s = await reached("/one", (x) => ["done", "error"].includes(x.status));
check(s && s.status === "done" && fs.statSync(s.file).size > data.length * 0.9, "кнопка «Скачать» на видео: " + JSON.stringify(s));
await wait(500);
shot("done");
await ask({ url: base + "one.mp4", referer: base + "one", format: "mp3", audio: true });
s = await reached("/one.mp4", (x) => ["done", "error"].includes(x.status));
check(s && String(s.file).endsWith(".mp3") && fs.existsSync(s.file), "MP3: " + (s && (s.file || s.error)));
if (s && s.id) { await ask({ reveal: s.id }); await wait(3000); shot("reveal"); if (MAC) console.log("       Finder:", sh(`osascript -e 'tell application "Finder" to get name of front window'`)); }

await ask({ url: base + "slow1.mp4", referer: base });
s = await reached("slow1", (x) => x.percent > 10);
if (check(!!s, "медленная загрузка идёт")) {
  await ask({ action: "pause", id: s.id });
  check(await reached("slow1", (x) => x.status === "paused", 10000), "пауза");
  await ask({ action: "resume", id: s.id });
  check(await reached("slow1", (x) => x.status === "done"), "продолжение до конца");
}
await ask({ url: base + "slow2.mp4", referer: base });
s = await reached("slow2", (x) => x.percent > 10);
if (s) await ask({ action: "cancel", id: s.id });
check(await reached("slow2", (x) => x.status === "cancelled", 10000), "отмена");
check(!files().some((f) => f.startsWith("slow2")), "после отмены ничего не осталось");

await ask({ url: base + "slow3.mp4", referer: base });
await reached("slow3", (x) => x.percent > 10);
await browser.close();
check(await until(() => files().some((f) => f.startsWith("slow3") && f.endsWith(".mp4")), 40000), "браузер закрыт посреди загрузки — файл скачан до конца");
console.log("       «Загрузки»:", files().join(" | "));
console.log("--- журнал помощника\n" + fs.readFileSync(path.join(root, "host", "log.txt"), "utf8").slice(-2500));
process.exit(failures ? 1 : 0);
