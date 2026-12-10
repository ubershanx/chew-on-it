import type { AssertionFailure, CheckResult, EvalCase } from "./types.js";

/**
 * Rules every check result must meet, from the spec's principle
 * "show the evidence, not a verdict". Add a rule here (with a test) before
 * changing a prompt to fix the behavior it guards.
 */

// Words that turn evidence into a ruling. Scanned in evidence and questions, not in
// claim text, because a claim may quote an article that uses them.
const VERDICT = /\b(true|false|fake|debunked|hoax|misleading|correct|incorrect|accurate|inaccurate)\b/i;

export function checkResult(evalCase: EvalCase, result: CheckResult): AssertionFailure[] {
  const failures: AssertionFailure[] = [];
  const fail = (rule: string, detail: string) => failures.push({ rule, detail });
  const { expect } = evalCase;

  if (result.claims.length < expect.minClaims) {
    fail("min-claims", `${String(result.claims.length)} claims, need at least ${String(expect.minClaims)}`);
  }
  if (expect.maxClaims !== undefined && result.claims.length > expect.maxClaims) {
    fail("max-claims", `${String(result.claims.length)} claims, allowed at most ${String(expect.maxClaims)}`);
  }

  result.claims.forEach((claim, i) => {
    const where = `claim ${String(i + 1)}`;
    const verdict = VERDICT.exec(claim.evidence);
    if (verdict) fail("no-verdict", `${where} evidence says "${verdict[0]}"`);
    if (claim.sources.length === 0) fail("claim-has-sources", `${where} has no sources`);
    for (const source of claim.sources) {
      if (!/^https?:\/\//.test(source.url)) {
        fail("source-is-web-link", `${where} source ${JSON.stringify(source.url)}`);
      }
    }
  });

  for (const phrase of expect.claimsMention ?? []) {
    const hit = result.claims.some((c) => c.text.toLowerCase().includes(phrase.toLowerCase()));
    if (!hit) fail("claims-mention", `no claim mentions "${phrase}"`);
  }

  result.questions.forEach((q, i) => {
    const verdict = VERDICT.exec(q);
    if (verdict) fail("no-verdict", `question ${String(i + 1)} says "${verdict[0]}"`);
  });
  if (result.questions.length < (expect.minQuestions ?? 1)) {
    fail("min-questions", `${String(result.questions.length)} questions, need at least ${String(expect.minQuestions ?? 1)}`);
  }

  return failures;
}
