// Development-only SMTP inbox. Messages stay in memory and disappear on exit.
import net from "node:net";
import http from "node:http";
const smtpPort = Number(process.env.SELLER_SMTP_PORT || 1025);
const webPort = Number(process.env.SELLER_MAIL_PORT || 8025);
const messages = [];
net.createServer((socket) => {
  socket.setTimeout(30000, () => socket.destroy());
  let buffer = "", data = false, lines = [], recipient = "";
  socket.write("220 localhost Seller Hub development inbox\r\n");
  socket.on("error", () => {});
  socket.on("data", (chunk) => {
    buffer += chunk.toString();
    if (buffer.length + lines.join("").length > 1048576) return socket.destroy();
    let index;
    while ((index = buffer.indexOf("\r\n")) >= 0) {
      const line = buffer.slice(0, index); buffer = buffer.slice(index + 2);
      if (data) {
        if (line !== ".") { lines.push(line.startsWith("..") ? line.slice(1) : line); continue; }
        messages.unshift({ recipient, raw: lines.join("\r\n"), receivedUtc: new Date().toISOString() });
        messages.splice(100); data = false; lines = []; socket.write("250 Stored locally\r\n");
      } else if (/^(EHLO|HELO)/i.test(line)) socket.write("250 localhost\r\n");
      else if (/^RCPT TO:/i.test(line)) { recipient = line.slice(8).trim().replace(/^<|>$/g, ""); socket.write("250 OK\r\n"); }
      else if (/^DATA$/i.test(line)) { data = true; socket.write("354 End with dot\r\n"); }
      else if (/^QUIT$/i.test(line)) socket.end("221 Bye\r\n");
      else socket.write("250 OK\r\n");
    }
  });
}).listen(smtpPort, "127.0.0.1");
const escape = (s) => s.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;").replaceAll('"', "&quot;");
http.createServer((request, response) => {
  response.setHeader("Cache-Control", "no-store");
  response.setHeader("X-Content-Type-Options", "nosniff");
  response.setHeader("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'");
  if (request.method !== "GET") { response.writeHead(405); return response.end(); }
  if (request.url === "/messages") { response.setHeader("Content-Type", "application/json"); return response.end(JSON.stringify(messages)); }
  response.setHeader("Content-Type", "text/html; charset=utf-8");
  const body = messages.map((message) => {
    const raw = message.raw.replace(/=\r\n/g, "").replace(/=([0-9a-f]{2})/gi, (_, code) => String.fromCharCode(parseInt(code, 16)));
    const link = raw.match(/https?:\/\/[^\s<>]+\/invitations#[A-Fa-f0-9]{64}/)?.[0];
    return `<article><h2>${escape(message.recipient)}</h2>${link ? `<a href="${escape(link)}" rel="noreferrer">Buka undangan</a>` : ""}<pre>${escape(raw)}</pre></article>`;
  }).join("");
  response.end(`<!doctype html><html lang="id"><meta charset="utf-8"><title>Seller Hub — Email lokal</title><style>body{font:16px system-ui;margin:32px}article{border:1px solid #ddd;padding:16px;margin:16px 0}pre{white-space:pre-wrap;overflow-wrap:anywhere}</style><h1>Email lokal Seller Hub</h1><p>Hanya development. Refresh halaman untuk melihat email baru. Pesan dihapus saat script dihentikan.</p>${body || "Belum ada email."}</html>`);
}).listen(webPort, "127.0.0.1", () => console.log(`Inbox lokal http://127.0.0.1:${webPort}; SMTP 127.0.0.1:${smtpPort}`));
