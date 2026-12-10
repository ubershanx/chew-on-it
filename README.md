# Chew On It

A phone app that turns what you read and watch into your own thinking, saved to your
own Notion or Google Drive. Nothing user-facing is built yet; this repo starts with
the engine's note format and the test harness.

```sh
npm install           # also turns on the pre-push hook
npm run verify:fast   # after every edit: types, lint, changed tests (<10 s)
npm run verify:full   # before done: secrets, all tests, evals, build
```

See `CLAUDE.md` for commands and rules.
