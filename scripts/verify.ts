/**
 * One command for "is this change done?": the proof for Phases 4, 5 and 6 of
 * the superset-coding-workflow skill. Runs every check, even after a failure,
 * so one run shows everything that is broken. Exits 1 if any check fails.
 *
 *   npm run verify
 */
import { spawnSync } from "node:child_process";

const steps: [name: string, command: string][] = [
  ["secrets", "npm run -s secrets:scan"],
  ["typecheck", "npm run -s typecheck"],
  ["lint", "npm run -s lint"],
  ["test", "npm run -s test"],
  ["eval", "npm run -s eval"],
];

const results = steps.map(([name, command]) => {
  console.log(`\n━━ ${name}: ${command}`);
  const started = Date.now();
  const { status } = spawnSync(command, { shell: true, stdio: "inherit" });
  return { name, command, ok: status === 0, seconds: (Date.now() - started) / 1000 };
});

console.log("\n━━ Verification summary");
for (const r of results) {
  console.log(`${r.ok ? "PASS" : "FAIL"}  ${r.name.padEnd(10)} ${r.seconds.toFixed(1).padStart(5)}s  ${r.command}`);
}
const failed = results.filter((r) => !r.ok);
console.log(failed.length === 0 ? "\nAll checks passed." : `\n${String(failed.length)} check(s) failed.`);
process.exitCode = failed.length === 0 ? 0 : 1;
