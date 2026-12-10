# Chew On It: repo rules

Phone app that turns what you read into your own reflections, saved to your own
Notion or Google Drive. Built with Flutter (Dart). Product vision lives in Notion
("Second brain app: one-page spec"); build specs live here, next to the code.

## How to work

Use the `superset-coding-workflow` skill for every change. This file is its Phase 2
input: commands, rules and gotchas.

## Commands

Two gates keep agent loops fast:

| Gate | Command | When | Runs |
|---|---|---|---|
| Fast | `dart run tool/verify.dart fast` | After every edit (Phase 4). Budget: 10 s. | format, analyze, guards, tests of packages with changed files |
| Full | `dart run tool/verify.dart full` | Once in adversarial review (Phase 5), before saying done. Paste its summary in the PR. | secret scan, format, analyze, guards, all tests, evals |

Single steps, while fixing one failure:

| What | Command |
|---|---|
| One test file | `dart test packages/engine/test/note_test.dart` (run from that package's folder) |
| One eval case | `dart run tool/eval.dart --case <id>` |
| Format / analyze | `dart format .` / `dart analyze --fatal-infos` |
| Repo guards | `dart run tool/guards.dart` |

First time on a machine: `dart pub get`, then `git config core.hooksPath .githooks` to
turn on the pre-push hook, which runs the full gate. CI runs the full gate on every PR.
If the fast gate warns that it went over 10 s, move the slow step to the full gate.

## Layout

A Dart pub workspace.

- `packages/engine/`: the reflection loop, no screens. `lib/src/note.dart` is the
  reflection note format.
- `packages/engine/lib/src/adapters/`: one folder per kind of outside service (ai,
  storage, source), one file per vendor. Interfaces live next to them. None yet.
- `lib/evals/` and `evals/`: AI checks. `evals/cases/` holds test articles,
  `evals/recorded/` holds saved check outputs, `lib/evals/assertions.dart` holds the
  rules every output must meet.
- `tool/`: verify, eval runner, secret scan, guards.
- Later: `app/` (Flutter, add it to `packages` in `tool/verify.dart` and to the
  workspace) and `server/` (news feed). The full gate gets a Flutter build step then.

## Invariants

- No API keys or tokens in the repo, ever. Keys live in the phone's secure storage.
- The check step shows evidence, never a verdict (`no-verdict` rule in `lib/evals/assertions.dart`).
- The app summarizes the key points and asks questions, but never writes the user's
  reflection. `renderNote` refuses an empty one.
- Every outside service (AI provider, storage, sources such as Readwise, news) sits
  behind an adapter interface. Engine code depends on the interface, never on a vendor.
  Swapping a vendor, or adding one users can opt in to, means writing one adapter;
  nothing else changes. `tool/guards.dart` blocks vendor package imports outside
  `lib/src/adapters/`; add each new vendor package to its list.
- Changing the note format (`note.dart`) is expensive: update the spec and tests in the same PR.

## Test rules

- Tests first (Phase 3). Show the failing run before the fix.
- No `skip:`, `@Skip`, `solo:` or `@Solo` in tests; the guards block them.
- An eval that can't run is a failure, never a skip.
- New AI behavior: add a rule to `assertions.dart` with a test, add or update a case in
  `evals/cases/`, then change the prompt.

## Adding an eval case

1. Add `evals/cases/<id>.json` (kind: solid, slanted or false; see existing cases).
2. Record the check output in `evals/recorded/<id>.json`. Until a live AI provider
   exists, write it by hand from what a good answer looks like.
3. `dart run tool/eval.dart --case <id>`.

The three current cases are placeholders. The spec calls for about 20 real articles.

## Harness rules learned

Phase 6 adds one or two lines here when a run hits a gotcha.

- Analyzer infos fail the gate (`--fatal-infos`); run `dart format .` and `dart analyze` before the fast gate to save a loop.
