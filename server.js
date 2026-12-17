import { createServer } from "node:http";
import { createReadStream, statSync } from "node:fs";
import { extname, resolve, sep } from "node:path";
import { createGzip } from "node:zlib";
import { pipeline } from "node:stream";

const ROOT = resolve("web");
const MIME_TYPES = new Map([
  [".html","text/html; charset=utf-8"],[".css","text/css; charset=utf-8"],
  [".js","text/javascript; charset=utf-8"],[".json","application/json; charset=utf-8"],
  [".webmanifest","application/manifest+json; charset=utf-8"],[".svg","image/svg+xml"],
  [".png","image/png"],[".ico","image/x-icon"],[".wasm","application/wasm"]
]);

export function createAppServer() {
  return createServer((request, response) => {
    response.setHeader("X-Content-Type-Options", "nosniff");
    response.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");
    response.setHeader("Permissions-Policy", "camera=(), microphone=(), geolocation=()");
    response.setHeader("Cross-Origin-Opener-Policy", "same-origin");
    response.setHeader("Cross-Origin-Embedder-Policy", "require-corp");
    response.setHeader("Cross-Origin-Resource-Policy", "same-origin");
    response.setHeader("Content-Security-Policy", [
      "default-src 'self'",
      "script-src 'self' 'unsafe-inline' 'unsafe-eval' 'wasm-unsafe-eval' https://cdn.emulatorjs.org",
      "style-src 'self' 'unsafe-inline'",
      "img-src 'self' data: blob: https://media.retroachievements.org",
      "font-src 'self' data:",
      "connect-src 'self' blob: https://cdn.emulatorjs.org https://retroachievements.org https://media.retroachievements.org",
      "worker-src 'self' blob:",
      "frame-src https:",
      "object-src 'none'",
      "base-uri 'self'",
      "form-action 'self'"
    ].join("; "));

    if (request.method !== "GET" && request.method !== "HEAD") {
      response.writeHead(405, { Allow:"GET, HEAD" }).end("Method not allowed");
      return;
    }

    let pathname;
    try { pathname = decodeURIComponent(new URL(request.url, "http://localhost").pathname); }
    catch { response.writeHead(400).end("Bad request"); return; }
    if (pathname === "/healthz") {
      response.writeHead(200, { "Content-Type":"application/json; charset=utf-8", "Cache-Control":"no-store" });
      response.end(JSON.stringify({ status:"ok" }));
      return;
    }

    const relative = pathname === "/" ? "index.html" : pathname.replace(/^\/+/, "");
    const file = resolve(ROOT, relative);
    if (file !== ROOT && !file.startsWith(`${ROOT}${sep}`)) {
      response.writeHead(400).end("Bad request");
      return;
    }
    let info;
    try { info = statSync(file); }
    catch { response.writeHead(404).end("Not found"); return; }
    if (!info.isFile()) { response.writeHead(404).end("Not found"); return; }

    const headers = {
      "Content-Type":MIME_TYPES.get(extname(file)) || "application/octet-stream",
      "Cache-Control":extname(file) === ".html" ? "no-cache" : "public, max-age=300",
      "Content-Length":info.size,
      "Vary":"Accept-Encoding"
    };
    const acceptsGzip = /\bgzip\b/.test(request.headers["accept-encoding"] || "") &&
      [".js",".css",".json",".html",".webmanifest"].includes(extname(file));
    if (acceptsGzip) {
      delete headers["Content-Length"];
      headers["Content-Encoding"] = "gzip";
      response.writeHead(200, headers);
      if (request.method === "HEAD") { response.end(); return; }
      pipeline(createReadStream(file), createGzip(), response, error => {
        if (error && !response.headersSent) response.writeHead(500).end("Server error");
      });
      return;
    }
    response.writeHead(200, headers);
    if (request.method === "HEAD") { response.end(); return; }
    pipeline(createReadStream(file), response, error => {
      if (error && !response.headersSent) response.writeHead(500).end("Server error");
    });
  });
}

if (process.argv[1] && resolve(process.argv[1]) === resolve(new URL(import.meta.url).pathname)) {
  const port = Number(process.env.PORT || 3000);
  createAppServer().listen(port, "0.0.0.0", () => console.log(`OmniRetro web listening on ${port}`));
}
