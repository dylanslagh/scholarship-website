// Cloudflare Pages build step: `npm run build`.
//
// 1. Checks the things that must agree. Any failure exits non-zero, so
//    Cloudflare abandons the deploy and the current site stays up.
// 2. Copies only the website itself into dist/, which is what gets published.
//    Notes, schema, config and scripts stay in the repo and off the site.
//
// functions/ is not copied: Cloudflare picks it up from the repo root.
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import ts from "typescript";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const dist = path.join(root, "dist");
const read = (file) => fs.readFileSync(path.join(root, file), "utf8");
const problems = [];

// --- Check: the backend code type-checks ---
const tsc = spawnSync(process.execPath, [path.join(root, "node_modules/typescript/bin/tsc"), "--noEmit"], {
  cwd: root,
  stdio: "inherit",
});
if (tsc.status !== 0) problems.push("The backend code has type errors (listed above).");

// --- Check: the form and the server require the same fields ---
// Uploads are required by apply.ts itself, not by REQUIRED_FIELDS.
const REQUIRED_UPLOADS = ["transcript", "essay"];
const applyHtml = read("apply.html").replace(/<!--[\s\S]*?-->/g, "");
const formRequired = new Set();
for (const [tag] of applyHtml.matchAll(/<(?:input|select|textarea)\b[^>]*>/g)) {
  if (!/\srequired(?=[\s=/>])/.test(tag)) continue;
  const name = tag.match(/\sname="([^"]+)"/);
  if (name) formRequired.add(name[1]);
  else problems.push(`apply.html has a required field with no name: ${tag}`);
}
const validationJs = ts.transpileModule(read("functions/lib/validation.ts"), {
  compilerOptions: { module: ts.ModuleKind.ES2022, target: ts.ScriptTarget.ES2022 },
}).outputText;
const { REQUIRED_FIELDS } = await import(
  "data:text/javascript;base64," + Buffer.from(validationJs).toString("base64")
);
const serverRequired = new Set([...Object.keys(REQUIRED_FIELDS), ...REQUIRED_UPLOADS]);
for (const field of serverRequired) {
  if (!formRequired.has(field)) problems.push(`"${field}" is required by the server but not by apply.html.`);
}
for (const field of formRequired) {
  if (!serverRequired.has(field)) problems.push(`"${field}" is required by apply.html but not by the server.`);
}

// --- Check: open/closed and the deadline match production's settings ---
const productionVars = read("wrangler.toml").match(/^\[vars\]\r?\n([\s\S]*?)(?=^\[|(?![\s\S]))/m)?.[1] ?? "";
const productionVar = (key) => productionVars.match(new RegExp(`^${key}\\s*=\\s*"([^"]*)"`, "m"))?.[1];
const siteConfig = new Function(`${read("assets/js/site-config.js")}\nreturn SiteConfig;`)();
if (String(siteConfig.applicationsOpen) !== productionVar("APPLICATIONS_OPEN")) {
  problems.push(
    `Applications open: site-config.js says ${siteConfig.applicationsOpen}, ` +
      `wrangler.toml [vars] says ${productionVar("APPLICATIONS_OPEN")}.`
  );
}
if (siteConfig.deadline !== productionVar("DEADLINE")) {
  problems.push(
    `Deadline: site-config.js says "${siteConfig.deadline}", wrangler.toml [vars] says "${productionVar("DEADLINE")}".`
  );
}

// --- Copy the website into dist/ ---
const PUBLIC_EXTENSIONS = new Set([".html", ".svg", ".ico", ".png", ".jpg", ".jpeg", ".webp", ".pdf"]);
const PUBLIC_NAMES = new Set(["_headers", "_redirects", "robots.txt", "sitemap.xml"]);
fs.rmSync(dist, { recursive: true, force: true });
fs.mkdirSync(dist);
for (const entry of fs.readdirSync(root, { withFileTypes: true })) {
  if (!entry.isFile()) continue;
  if (PUBLIC_NAMES.has(entry.name) || PUBLIC_EXTENSIONS.has(path.extname(entry.name).toLowerCase())) {
    fs.copyFileSync(path.join(root, entry.name), path.join(dist, entry.name));
  }
}
fs.cpSync(path.join(root, "assets"), path.join(dist, "assets"), { recursive: true });

// --- Check: every local file a page points at was published ---
for (const page of fs.readdirSync(dist).filter((name) => name.endsWith(".html"))) {
  const html = fs.readFileSync(path.join(dist, page), "utf8").replace(/<!--[\s\S]*?-->/g, "");
  for (const [, link] of html.matchAll(/\s(?:src|href)="([^"]+)"/g)) {
    if (/^(?:[a-z][a-z0-9+.-]*:|\/\/|#|\/api\/)/i.test(link)) continue;
    const target = decodeURIComponent(link.split(/[?#]/)[0]).replace(/^\//, "") || "index.html";
    if (!fs.existsSync(path.join(dist, target))) problems.push(`${page} points at ${link}, which isn't published.`);
  }
}

if (problems.length) {
  console.error("\nNot publishing. Fix these first:\n" + problems.map((p) => `  - ${p}`).join("\n"));
  process.exit(1);
}
console.log("All checks passed. The website is in dist/.");
