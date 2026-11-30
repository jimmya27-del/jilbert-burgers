const http = require("http");
const fs = require("fs");
const { execFile } = require("child_process");
const path = require("path");

const ROOT = __dirname;
const PORT = 8787;
let running = false;

// ===== F4-T2: servidor de estaticos (aditivo) =====
const MIME_STATIC = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".jpeg": "image/jpeg",
  ".jpg": "image/jpeg",
  ".png": "image/png",
  ".mp4": "video/mp4",
  ".svg": "image/svg+xml"
};
function servirEstatico(req, res) {
  try {
    var u = (req.url || "/").split("?")[0];
    var rel;
    if (u === "/" || u === "") rel = "index.html";
    else if (u === "/categoria" || u === "/categoria.html") rel = "categoria.html";
    else rel = u.replace(/^\/+/, "");
    var safe = path.normalize(rel).replace(/^(\.\.[\/\\])+/, "");
    var full = path.resolve(ROOT, safe);
    if (full.indexOf(ROOT) !== 0) { res.writeHead(403); res.end("forbidden"); return true; }
    var ext = path.extname(full).toLowerCase();
    // F5-T3: whitelist explicita (rutas raiz publicas + assets/* con MIME permitido)
    var relPosix = safe.replace(/\\/g, "/");
    var RUTAS_RAIZ_OK = (
      relPosix === "index.html" ||
      relPosix === "categoria.html" ||
      relPosix === "hamburguesas.html" ||
      relPosix === "combos.html" ||
      relPosix === "bebidas.html" ||
      relPosix === "salchipapas.html"
    );
    var ES_ASSET = relPosix.indexOf("assets/") === 0;
    var MIME_OK = !!MIME_STATIC[ext];
    if (!(RUTAS_RAIZ_OK || (ES_ASSET && MIME_OK))) { res.writeHead(404); res.end("404"); return true; }
    if (!fs.existsSync(full) || !fs.statSync(full).isFile()) return false;
    var ct = MIME_STATIC[ext];
    var data = fs.readFileSync(full);
    res.writeHead(200, { "Content-Type": ct, "Cache-Control": "no-store", "Access-Control-Allow-Origin": "*" });
    res.end(data);
    return true;
  } catch (e) {
    res.writeHead(500); res.end("error"); return true;
  }
}
// ===== fin F4-T2 =====

const server = http.createServer((req, res) => {
  if (req.method === "GET") {
    var __u = (req.url || "").split("?")[0];
    if (__u !== "/admin" && __u.indexOf("/publicar") !== 0) { if (servirEstatico(req, res)) return; }
  }

  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Methods", "GET,POST,OPTIONS");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type");
  if (req.method === "OPTIONS") { res.writeHead(204); res.end(); return; }

  if (req.method === "GET" && (req.url === "/" || req.url === "/admin")) {
    fs.readFile(path.join(ROOT, "admin.html"), (e, b) => {
      if (e) { res.writeHead(500); res.end("admin.html no encontrado"); return; }
      res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
      res.end(b);
    });
    return;
  }

  if (req.method === "POST" && req.url === "/publicar") {
    if (running) {
      res.writeHead(409, { "Content-Type": "application/json; charset=utf-8" });
      res.end(JSON.stringify({ ok: false, error: "ya_en_curso" }));
      return;
    }
    running = true;
    execFile("cmd.exe", ["/c", "publicar-tasa.bat < nul"], { cwd: ROOT, windowsHide: true, timeout: 120000 }, (err, stdout, stderr) => {
      running = false;
      const code = err && typeof err.code === "number" ? err.code : 0;
      res.writeHead(200, { "Content-Type": "application/json; charset=utf-8" });
      res.end(JSON.stringify({ ok: !err, exit: code, stdout: stdout || "", stderr: stderr || "" }));
    });
    return;
  }

  res.writeHead(404); res.end("404");
});

server.listen(PORT, "127.0.0.1", () => {
  console.log("Jilbert admin server: http://127.0.0.1:" + PORT + "/admin");
  console.log("POST /publicar -> publicar-tasa.bat");
});
