# Chew On It

A phone app that turns what you read and watch into your own thinking, saved to your
own Notion or Google Drive. Built with Flutter. Nothing user-facing is built yet; this
repo starts with the engine's note format and the test harness.

```sh
dart pub get
git config core.hooksPath .githooks   # pre-push runs the full gate
dart run tool/verify.dart fast        # after every edit (<10 s)
dart run tool/verify.dart full        # before done: secrets, all tests, evals
```

See `CLAUDE.md` for commands and rules.
