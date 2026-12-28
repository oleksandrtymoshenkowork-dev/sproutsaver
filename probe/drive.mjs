import puppeteer from "puppeteer-core";
import { execSync } from "node:child_process";
const root = process.env.ROOT, sh = (c) => { try { return execSync(c, { encoding: "utf8", timeout: 20000 }).trim(); } catch (e) { return "ERR " + (e.stderr || e.message).trim().slice(0, 300); } };
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
const ask = (js) => sh(`osascript -e 'tell application "System Events" to tell process "UserNotificationCenter" to ${js}'`);
const browser = await puppeteer.launch({ executablePath: "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", headless: false, pipe: true, enableExtensions: true, userDataDir: "/tmp/prof", args: ["--no-first-run", "--no-default-browser-check"] });
console.log(await browser.version(), "id", await browser.installExtension(root + "/probe/ext"));
const target = await browser.waitForTarget((t) => t.type() === "service_worker" && t.url().includes("bcidiahbaobcegpipddiaclahocmafgp"), { timeout: 20000 });
const worker = await target.worker();
async function round(tag, pick) {
  let answer = null;
  const p = worker.evaluate((t) => globalThis.go(t), tag).then((a) => { answer = a; }, (e) => { answer = "EVAL " + e.message; });
  await wait(6000);
  sh(`screencapture -x "${root}/out/prompt-${tag}.png"`);
  console.log(tag, "answer before click:", answer);
  console.log(tag, "texts:", ask("get value of every static text of window 1"));
  console.log(tag, "buttons:", ask("get name of every button of window 1"));
  if (answer === null) for (const b of pick) { const r = ask(`click button "${b}" of window 1`); console.log("click", b, r); if (!r.startsWith("ERR")) break; }
  await Promise.race([p, wait(15000)]);
  console.log(tag, "answer:", answer);
  sh(`screencapture -x "${root}/out/after-${tag}.png"`);
}
await round("deny", ["Don’t Allow", "Don't Allow"]);
console.log("log so far\n" + sh("cat /tmp/probe-host.log"));
console.log("reset", sh("tccutil reset SystemPolicyDownloadsFolder"));
await round("allow", ["Allow", "OK"]);
console.log("quitting Chrome", new Date().toTimeString());
await browser.close();
