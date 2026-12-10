// @ts-check
import js from "@eslint/js";
import tseslint from "typescript-eslint";

// Outside services (AI, storage, sources like Readwise, news) are reached only
// through adapters in src/adapters/, so a vendor can be swapped or added by
// writing one adapter. Add each new vendor SDK to this list.
const VENDOR_SDKS = [
  "@anthropic-ai/*",
  "openai",
  "@google/genai",
  "@google/generative-ai",
  "googleapis",
  "@googleapis/*",
  "@notionhq/*",
  "readwise*",
  "@readwise/*",
];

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
    files: ["**/*.ts"],
    ignores: ["src/adapters/**"],
    rules: {
      "no-restricted-imports": [
        "error",
        {
          patterns: [
            {
              group: VENDOR_SDKS,
              message: "Vendor SDKs belong in src/adapters/. Depend on the adapter interface instead.",
            },
          ],
        },
      ],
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
