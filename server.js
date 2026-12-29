import express from "express";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
const PORT = Number(process.env.PORT) || 3000;
const HOST = "0.0.0.0";
const websiteDir = path.join(__dirname, "website");
const indexFile = path.join(websiteDir, "index.html");
const docsFile = path.join(websiteDir, "docs.html");

app.disable("x-powered-by");

app.get(["/", "/index.html"], (_req, res) => {
  res.sendFile(fs.existsSync(indexFile) ? indexFile : docsFile);
});

app.get("/smart-combat-tutorial.html", (_req, res) => {
  const tutorialFile = path.join(websiteDir, "smart-combat-tutorial.html");
  if (fs.existsSync(tutorialFile)) {
    res.sendFile(tutorialFile);
    return;
  }
  res.redirect("/docs.html#auto-attack-combo");
});

app.use(express.static(websiteDir));

app.use((_req, res) => {
  res.status(404).sendFile(docsFile);
});

app.listen(PORT, HOST, () => {
  console.log(`Grimlite Ri preview server running at http://${HOST}:${PORT}`);
});
