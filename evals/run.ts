/**
 * Eval runner: runs every case in evals/cases through a check provider and
 * applies the rules in assertions.ts.
 *
 *   npm run eval                       recorded outputs (offline, deterministic)
 *   npm run eval -- --case solid-monsoon
 *
 * A missing output is a failure, never a skip: an eval that can't run must not pass.
 * A live AI provider plugs in as another CheckProvider once the engine has prompts.
 */
import { mkdir, readdir, readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { parseArgs } from "node:util";
import { checkResult } from "./assertions.js";
import type { AssertionFailure, CheckProvider, CheckResult, EvalCase } from "./types.js";

const ROOT = import.meta.dirname;

const recordedProvider: CheckProvider = async (evalCase) => {
  const raw = await readFile(join(ROOT, "recorded", `${evalCase.id}.json`), "utf8");
  return JSON.parse(raw) as CheckResult;
};

const providers: Record<string, CheckProvider> = { recorded: recordedProvider };

async function loadCases(only?: string): Promise<EvalCase[]> {
  const files = (await readdir(join(ROOT, "cases"))).filter((f) => f.endsWith(".json")).sort();
  const cases = await Promise.all(
    files.map(async (f) => JSON.parse(await readFile(join(ROOT, "cases", f), "utf8")) as EvalCase),
  );
  return only === undefined ? cases : cases.filter((c) => c.id === only);
}

async function main(): Promise<number> {
  const { values } = parseArgs({
    options: { provider: { type: "string", default: "recorded" }, case: { type: "string" } },
  });
  const provider = providers[values.provider];
  if (provider === undefined) {
    console.error(`Unknown provider "${values.provider}". Known: ${Object.keys(providers).join(", ")}`);
    return 2;
  }

  const cases = await loadCases(values.case);
  if (cases.length === 0) {
    console.error("No eval cases found. An empty eval run is a failure.");
    return 1;
  }

  const results: { id: string; kind: string; failures: AssertionFailure[] }[] = [];
  for (const evalCase of cases) {
    let failures: AssertionFailure[];
    try {
      failures = checkResult(evalCase, await provider(evalCase));
    } catch (error) {
      failures = [{ rule: "provider-error", detail: error instanceof Error ? error.message : String(error) }];
    }
    results.push({ id: evalCase.id, kind: evalCase.kind, failures });
    const mark = failures.length === 0 ? "PASS" : "FAIL";
    console.log(`${mark}  ${evalCase.kind.padEnd(7)} ${evalCase.id}`);
    for (const f of failures) console.log(`        ${f.rule}: ${f.detail}`);
  }

  const failed = results.filter((r) => r.failures.length > 0).length;
  console.log(`\n${String(results.length - failed)}/${String(results.length)} eval cases passed (provider: ${values.provider})`);

  await mkdir(join(ROOT, "results"), { recursive: true });
  await writeFile(
    join(ROOT, "results", "latest.json"),
    JSON.stringify({ provider: values.provider, at: new Date().toISOString(), results }, null, 2),
  );
  return failed === 0 ? 0 : 1;
}

process.exitCode = await main();
