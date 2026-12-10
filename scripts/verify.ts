/**
 * Two gates, so agent loops stay fast:
 *
 *   npm run verify:fast   after every edit. Lint, type check, tests for changed
 *                         files. Budget: 10 seconds.
 *   npm run verify:full   once, in adversarial review, before saying a change is
 *                         done. Secret scan, all tests, evals, production build.
 *
 * Each gate runs every step even after a failure, so one run shows everything
 * that is broken, then prints a summary to paste into the PR. Exits 1 on any failure.
 */
import { spawnSync } from "node:child_process";

type Step = [name: string, command: string];

const FAST: Step[] = [
  ["typecheck", "npm run -s typecheck"],
  ["lint", "npm run -s lint"],
  ["test:changed", "npm run -s test:changed"],
];

const FULL: Step[] = [
  ["secrets", "npm run -s secrets:scan"],
  ["typecheck", "npm run -s typecheck"],
  ["lint", "npm run -s lint"],
  ["test", "npm run -s test"],
  ["eval", "npm run -s eval"],
  ["build", "npm run -s build"],
];

const FAST_BUDGET_SECONDS = 10;

const tier = process.argv[2];
if (tier !== "fast" && tier !== "full") {
  console.error("Usage: tsx scripts/verify.ts fast|full");
  process.exit(2);
}

const started = Date.now();
const results = (tier === "fast" ? FAST : FULL).map(([name, command]) => {
  console.log(`\n━━ ${name}: ${command}`);
  const stepStarted = Date.now();
  const { status } = spawnSync(command, { shell: true, stdio: "inherit" });
  return { name, command, ok: status === 0, seconds: (Date.now() - stepStarted) / 1000 };
});
const total = (Date.now() - started) / 1000;

console.log(`\n━━ verify:${tier} summary`);
for (const r of results) {
  console.log(`${r.ok ? "PASS" : "FAIL"}  ${r.name.padEnd(12)} ${r.seconds.toFixed(1).padStart(5)}s  ${r.command}`);
}
const failed = results.filter((r) => !r.ok);
console.log(
  failed.length === 0
    ? `\nAll ${String(results.length)} checks passed in ${total.toFixed(1)}s.`
    : `\n${String(failed.length)} check(s) failed.`,
);
if (tier === "fast" && total > FAST_BUDGET_SECONDS) {
  // A warning, not a failure: a slow machine shouldn't break the loop. Fix the cause.
  console.warn(
    `WARNING: verify:fast took ${total.toFixed(1)}s, over the ${String(FAST_BUDGET_SECONDS)}s budget. ` +
      "Move the slow step to verify:full or narrow it.",
  );
}
process.exitCode = failed.length === 0 ? 0 : 1;
