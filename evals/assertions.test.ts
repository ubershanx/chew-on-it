import { describe, expect, it } from "vitest";
import { checkResult } from "./assertions.js";
import type { CheckResult, EvalCase } from "./types.js";

const evalCase: EvalCase = {
  id: "t",
  kind: "solid",
  article: { url: "https://example.com", title: "T", text: "..." },
  expect: { minClaims: 1, maxClaims: 2, claimsMention: ["rainfall"], minQuestions: 1 },
};

const good: CheckResult = {
  claims: [
    {
      text: "Rainfall was 20% above average.",
      evidence: "The weather office's season report gives 19.6%.",
      sources: [{ title: "IMD report", url: "https://imd.example/report" }],
    },
  ],
  questions: ["What does this mean for reservoir levels?"],
};

const rules = (result: CheckResult) => checkResult(evalCase, result).map((f) => f.rule);

describe("checkResult", () => {
  it("passes a result that shows evidence and asks a question", () => {
    expect(checkResult(evalCase, good)).toEqual([]);
  });

  it("fails when the evidence hands down a verdict", () => {
    const verdict = structuredClone(good);
    verdict.claims[0]!.evidence = "This claim is FALSE.";
    expect(rules(verdict)).toContain("no-verdict");
  });

  it("fails when a claim has no sources", () => {
    const bare = structuredClone(good);
    bare.claims[0]!.sources = [];
    expect(rules(bare)).toContain("claim-has-sources");
  });

  it("fails when a source link is not http(s)", () => {
    const bad = structuredClone(good);
    bad.claims[0]!.sources = [{ title: "x", url: "javascript:alert(1)" }];
    expect(rules(bad)).toContain("source-is-web-link");
  });

  it("fails on too few or too many claims", () => {
    expect(rules({ ...good, claims: [] })).toContain("min-claims");
    const many = { ...good, claims: [good.claims[0]!, good.claims[0]!, good.claims[0]!] };
    expect(rules(many)).toContain("max-claims");
  });

  it("fails when a required topic is never mentioned", () => {
    const off = structuredClone(good);
    off.claims[0]!.text = "Something else entirely.";
    expect(rules(off)).toContain("claims-mention");
  });

  it("fails when there are too few questions", () => {
    expect(rules({ ...good, questions: [] })).toContain("min-questions");
  });
});
