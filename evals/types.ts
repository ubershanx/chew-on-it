import type { CheckedClaim } from "../src/engine/note.js";

/** What the AI check step returns for one article. */
export interface CheckResult {
  claims: (CheckedClaim & { evidence: string })[];
  questions: string[];
}

export interface Article {
  url: string;
  title: string;
  text: string;
}

/** One fixed test article and what a good check must do with it. */
export interface EvalCase {
  id: string;
  /** solid, slanted or false: the spec asks for a mix of all three. */
  kind: "solid" | "slanted" | "false";
  article: Article;
  expect: {
    minClaims: number;
    maxClaims?: number;
    /** Phrases at least one claim must mention (case-insensitive). */
    claimsMention?: string[];
    minQuestions?: number;
  };
}

/** Anything that turns an article into a CheckResult: recorded fixtures now, a live AI later. */
export type CheckProvider = (evalCase: EvalCase) => Promise<CheckResult>;

export interface AssertionFailure {
  rule: string;
  detail: string;
}
