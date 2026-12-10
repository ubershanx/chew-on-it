/**
 * Fails if a tracked or staged file looks like it holds an API key.
 * Invariant: AI keys live in the phone's secure storage, never in this repo.
 */
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const PATTERNS: [string, RegExp][] = [
  ["Anthropic key", /sk-ant-[A-Za-z0-9_-]{20,}/],
  ["OpenAI key", /sk-(proj-)?[A-Za-z0-9]{32,}/],
  ["Google API key", /AIza[0-9A-Za-z_-]{35}/],
  ["Notion token", /(secret_|ntn_)[A-Za-z0-9]{40,}/],
  ["GitHub token", /gh[pousr]_[A-Za-z0-9]{36,}/],
  ["Private key", /-----BEGIN [A-Z ]*PRIVATE KEY-----/],
];

const files = execFileSync("git", ["ls-files", "--cached", "--others", "--exclude-standard"], {
  encoding: "utf8",
})
  .split("\n")
  .filter((f) => f !== "" && !f.endsWith("package-lock.json"));

const hits: string[] = [];
for (const file of files) {
  let text: string;
  try {
    text = readFileSync(file, "utf8");
  } catch (error) {
    // A file listed by git but deleted from the work tree has nothing to scan.
    if ((error as NodeJS.ErrnoException).code === "ENOENT") continue;
    throw error;
  }
  for (const [name, pattern] of PATTERNS) {
    if (pattern.test(text)) hits.push(`${file}: looks like a ${name}`);
  }
}

if (hits.length > 0) {
  console.error(`Possible secrets found:\n${hits.map((h) => `  ${h}`).join("\n")}`);
  process.exitCode = 1;
} else {
  console.log(`No secrets found in ${String(files.length)} files.`);
}
