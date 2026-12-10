// @ts-check
import js from "@eslint/js";
import tseslint from "typescript-eslint";

const noSkippedTests = ["it", "test", "describe"].flatMap((object) => [
  { object, property: "skip", message: "Don't skip tests to get green. Fix the test or the code." },
  { object, property: "only", message: "Remove .only before committing." },
  { object, property: "todo", message: "Write the test now (Phase 3), or track it outside the code." },
]);

export default tseslint.config(
  { ignores: ["node_modules", "coverage", "dist"] },
  js.configs.recommended,
  ...tseslint.configs.strictTypeChecked,
  {
    languageOptions: {
      parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname },
    },
    rules: {
      // Silent failure modes (Phase 5 invariant audit).
      "no-empty": ["error", { allowEmptyCatch: false }],
      "@typescript-eslint/no-explicit-any": "error",
      "@typescript-eslint/no-floating-promises": "error",
      "no-restricted-properties": ["error", ...noSkippedTests],
    },
  },
  {
    // Tests may assert that fixture data exists.
    files: ["**/*.test.ts"],
    rules: { "@typescript-eslint/no-non-null-assertion": "off" },
  },
  {
    files: ["eslint.config.js"],
    extends: [tseslint.configs.disableTypeChecked],
  },
);
