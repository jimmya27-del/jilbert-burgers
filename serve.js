const http = require("http");
const fs = require("fs");
const { execFile } = require("child_process");
const path = require("path");

const ROOT = __dirname;
const PORT = 8787;
let running = false;

const server = http.createServer((req, res) => {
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
