import http from "node:http";
import { toRows, AppRow } from "./apps";

const argo = process.env.ARGOCD_URL ?? "http://127.0.0.1:8081";
const password = process.env.ARGOCD_PASSWORD ?? "";
const port = Number(process.env.PORT ?? 3000);

async function listApps(): Promise<AppRow[]> {
  const login = await fetch(`${argo}/api/v1/session`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ username: "admin", password }),
  });
  if (!login.ok) throw new Error(`ArgoCD login failed: ${login.status}`);
  const { token } = (await login.json()) as { token: string };
  const res = await fetch(`${argo}/api/v1/applications`, { headers: { authorization: `Bearer ${token}` } });
  if (!res.ok) throw new Error(`ArgoCD list failed: ${res.status}`);
  return toRows((await res.json()) as Parameters<typeof toRows>[0]);
}

const esc = (s: string) => s.replace(/[&<>"]/g, (c) => `&#${c.charCodeAt(0)};`);

function page(rows: AppRow[]): string {
  const body = rows
    .map(
      (r) => `<tr><td>${esc(r.name)}</td><td>${esc(r.namespace)}</td>` +
        `<td class="${esc(r.sync)}">${esc(r.sync)}</td><td class="${esc(r.health)}">${esc(r.health)}</td>` +
        `<td>${esc(r.revision)}</td><td>${esc(r.image)}</td></tr>`,
    )
    .join("");
  return `<!doctype html><meta charset="utf-8"><title>Paved Road Portal</title>
<style>body{font:15px system-ui;margin:2rem;color:#1d2433}h1{font-size:1.4rem}table{border-collapse:collapse;width:100%}
th,td{padding:.5rem .8rem;border-bottom:1px solid #dde2ea;text-align:left}th{background:#f3f5f9}
.Synced,.Healthy{color:#15803d;font-weight:600}.OutOfSync,.Degraded,.Missing{color:#b91c1c;font-weight:600}.Progressing{color:#b45309}</style>
<h1>Paved Road Portal: deployed services</h1>
<p>${rows.length} applications from ArgoCD</p>
<table><tr><th>Application</th><th>Namespace</th><th>Sync</th><th>Health</th><th>Revision</th><th>Image</th></tr>${body}</table>
<script>setTimeout(()=>location.reload(),15000)</script>`;
}

http
  .createServer(async (req, res) => {
    try {
      if (req.url === "/healthz") return void res.writeHead(200).end("ok");
      const rows = await listApps();
      if (req.url === "/api/apps") {
        res.writeHead(200, { "content-type": "application/json" }).end(JSON.stringify(rows));
      } else {
        res.writeHead(200, { "content-type": "text/html" }).end(page(rows));
      }
    } catch (e) {
      res.writeHead(502, { "content-type": "text/plain" }).end(String(e));
    }
  })
  .listen(port, () => console.log(JSON.stringify({ msg: "portal listening", port, argo })));
