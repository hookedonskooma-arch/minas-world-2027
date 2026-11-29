import { createHash } from "node:crypto";
import { spawnSync } from "node:child_process";
import { chmodSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { inflateRawSync } from "node:zlib";

const release = "4.7.2-stable";
const base = `https://github.com/godotengine/godot-builds/releases/download/${release}/Godot_v${release}`;
const engineHash = "cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4";
const templateHash = "d3ee2f08cef0cf3cf6678a6355a92a8db48ccdd35cbd2e8bfd5f0e8a0b4032a0";
const directory = mkdtempSync(join(tmpdir(), "mina-godot-"));

function run(command, args, options = {}) {
  const result = spawnSync(command, args, { stdio: "inherit", ...options });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(`${command} failed with exit code ${result.status}`);
  return result.stdout;
}

function download(url, file, extra = []) {
  run("curl", ["--fail", "--location", "--silent", "--show-error", "--retry", "2",
    "--max-time", "110", "--max-filesize", "200000000", ...extra, "--output", file, url]);
}

function verify(bytes, expected) {
  if (createHash("sha256").update(bytes).digest("hex") !== expected) {
    throw new Error("Godot download checksum mismatch");
  }
}

try {
  if (process.platform !== "linux" || process.arch !== "x64") {
    throw new Error("This CI bootstrap needs Linux x64. Use build-web.mjs for local exports.");
  }
  const engineZip = join(directory, "engine.zip");
  const engineName = `Godot_v${release}_linux.x86_64`;
  download(`${base}_linux.x86_64.zip`, engineZip);
  verify(readFileSync(engineZip), engineHash);
  const engine = join(directory, engineName);
  writeFileSync(engine, run("unzip", ["-p", engineZip, engineName], {
    stdio: ["ignore", "pipe", "inherit"], maxBuffer: 180 * 1024 * 1024
  }));
  chmodSync(engine, 0o755);

  // Extract only the single-threaded Web template from the pinned release archive.
  const rangeFile = join(directory, "web-range");
  download(`${base}_export_templates.tpz?mina-web-template=4.7.2`, rangeFile,
    ["--range", "1053533745-1063755633", "--max-filesize", "11000000"]);
  const record = readFileSync(rangeFile);
  if (record.length !== 10221889 || record.readUInt32LE(0) !== 0x04034b50 ||
      record.readUInt16LE(8) !== 8) throw new Error("Unexpected Web template ZIP record");
  const nameLength = record.readUInt16LE(26);
  const start = 30 + nameLength + record.readUInt16LE(28);
  if (record.toString("utf8",30,30+nameLength) !== "templates/web_nothreads_release.zip") {
    throw new Error("Unexpected Web template archive entry");
  }
  const bytes = inflateRawSync(record.subarray(start,start+10221796));
  verify(bytes, templateHash);
  const template = join(directory, "web_nothreads_release.zip");
  writeFileSync(template, bytes);
  run(process.execPath, [fileURLToPath(new URL("./build-web.mjs",import.meta.url))], {
    env: { ...process.env, GODOT: engine, GODOT_WEB_TEMPLATE: template }
  });
} finally {
  rmSync(directory,{recursive:true,force:true});
}
