import test from "node:test";
import assert from "node:assert/strict";
import { createAppServer } from "../server.js";

test("server provides a health endpoint and isolation headers", async t => {
  const server = createAppServer();
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const response = await fetch(`${base}/healthz`);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), {status:"ok"});
  assert.equal(response.headers.get("cross-origin-opener-policy"), "same-origin");
  assert.equal(response.headers.get("cross-origin-embedder-policy"), "require-corp");
});

test("server safely serves the app and rejects traversal", async t => {
  const server = createAppServer();
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  t.after(() => new Promise(resolve => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const app = await fetch(base);
  assert.equal(app.status, 200);
  assert.match(await app.text(), /OmniRetro/);
  const traversal = await fetch(`${base}/..%2fserver.js`);
  assert.equal(traversal.status, 400);
});
