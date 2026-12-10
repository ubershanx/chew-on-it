import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: ["src/**/*.test.ts", "evals/**/*.test.ts"],
    // A stray .only would silently skip the rest of the suite.
    allowOnly: false,
  },
});
