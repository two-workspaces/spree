// Waits until the Store API answers with this deploy's key. Exits 0 when it does. When the Spree
// service shows its notice page (too little memory, an empty variable), serves a page saying so.
const http = require("http");
const base = process.env.SPREE_API_URL.replace(/\/+$/, "");
const headers = { "x-spree-api-key": process.env.SPREE_PUBLISHABLE_KEY };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

(async () => {
  for (let i = 0; i < 180; i++) {
    let reason = "";
    try {
      const r = await fetch(`${base}/api/v3/store/store`, { headers });
      if (r.ok) process.exit(0);
      reason = `HTTP ${r.status}`;
      if (r.headers.get("x-spree-notice")) {
        console.log("== the Spree service is showing a notice instead of running; see its address");
        const page = `<!doctype html><meta charset="utf-8"><title>Shop not started</title><body style="font:16px/1.5 system-ui,sans-serif;max-width:40em;margin:4em auto;padding:0 1em"><h1>The Spree service is not running yet</h1><p>Open the Spree service's address: its page says what to change. Then redeploy Spree and this service.</p>`;
        http.createServer((q, s) => s.writeHead(200, { "content-type": "text/html; charset=utf-8" }).end(page))
          .listen(+process.env.PORT || 3001, "::");
        return;
      }
    } catch (e) {
      reason = (e.cause && e.cause.code) || e.message;
    }
    if (i % 6 === 0) console.log(`== waiting for Spree at ${base} (${reason})`);
    await sleep(5000);
  }
  console.error("== Spree did not answer within 15 minutes");
  process.exit(1);
})();
