import { spawnSync } from "node:child_process";
import { cpSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

const root = fileURLToPath(new URL("../", import.meta.url));
const game = join(root, "game");
const web = join(root, "web");
const output = join(web, "public");
const index = join(output, "index.html");
const godot = process.env.GODOT || "godot";
const preset = join(game, "export_presets.cfg");
const original = readFileSync(preset, "utf8");

function run(args) {
  const result = spawnSync(godot, ["--headless", "--path", game, ...args], {
    stdio: "inherit"
  });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error("Godot failed with exit code " + result.status);
}

mkdirSync(output, { recursive: true });
try {
  if (process.env.GODOT_WEB_TEMPLATE) {
    const template = process.env.GODOT_WEB_TEMPLATE.replaceAll("\\", "/");
    const changed = original.replace(
      /^variant\/extensions_support=false/m,
      'custom_template/release=' + JSON.stringify(template) + '\n$&'
    );
    writeFileSync(preset, changed);
  }
  run(["--editor", "--import", "--quit"]);
  run(["--export-release", "Web", index]);
} finally {
  if (process.env.GODOT_WEB_TEMPLATE) writeFileSync(preset, original);
}

cpSync(join(web, "static"), output, { recursive: true });
const shell = readFileSync(index, "utf8");
writeFileSync(
  index,
  shell
    .replace("</head>", '<link rel="stylesheet" href="/feedback.css"></head>')
    .replace("</body>", '<script defer src="/feedback.js"></script></body>')
);
