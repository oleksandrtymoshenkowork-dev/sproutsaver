globalThis.go = (tag) => new Promise((r) => {
  const p = (globalThis.port = chrome.runtime.connectNative("com.local.sproutsaver"));
  p.onMessage.addListener((m) => r(JSON.stringify(m)));
  p.onDisconnect.addListener(() => r("disconnect " + (chrome.runtime.lastError || {}).message));
  p.postMessage({ tag });
});
