# Chew On It: repo rules

Phone app that turns what you read into your own reflections, saved to your own
Notion or Google Drive. Product vision lives in Notion ("Second brain app: one-page
spec"); build specs live here, next to the code.

## How to work

Use the `superset-coding-workflow` skill for every change. This file is its Phase 2
input: commands, rules and gotchas.

## Commands

Two gates keep agent loops fast:

| Gate | Command | When | Runs |
|---|---|---|---|
| Fast | `npm run verify:fast` | After every edit (Phase 4). Budget: 10 s. | type check, lint, tests for changed files |
| Full | `npm run verify:full` | Once in adversarial review (Phase 5), before saying done. Paste its summary in the PR. | secret scan, type check, lint, all tests, evals, build |

Single steps, while fixing one failure:

| What | Command |
|---|---|
| One test file | `npx vitest run path/to/file.test.ts` |
| One eval case | `npm run eval -- --case <id>` |
| Type check / lint / build | `npm run typecheck` / `npm run lint` / `npm run build` |

`npm install` also turns on the pre-push hook (`.githooks/pre-push`), which runs
`verify:full`. CI runs `verify:full` on every PR. If `verify:fast` warns that it went
over 10 s, move the slow step to the full gate.

## Layout

- `src/engine/`: the engine, no screens. `note.ts` is the reflection note format.
- `evals/`: AI checks. `cases/` holds test articles, `recorded/` holds saved check
  outputs, `assertions.ts` holds the rules every output must meet.
- `src/adapters/`: one folder per kind of outside service (ai, storage, source), one
  file per vendor. Interfaces live next to them. None yet.
- `scripts/`: verify and secret scan.
- Later: `app/` (Expo) and `server/` (news feed).

## Invariants

- No API keys or tokens in the repo, ever. Keys live in the phone's secure storage.
- The check step shows evidence, never a verdict (`no-verdict` rule in `evals/assertions.ts`).
- The app never writes the user's reflection. `renderNote` refuses an empty one.
- Every outside service (AI provider, storage, sources such as Readwise, news) sits
  behind an adapter interface. Engine code depends on the interface, never on a vendor.
  Swapping a vendor, or adding one users can opt in to, means writing one adapter in
  `src/adapters/<kind>/<vendor>.ts`; nothing else changes. Lint blocks vendor SDK
  imports outside `src/adapters/`.
- Changing the note format (`src/engine/note.ts`) is expensive: update the spec and tests in the same PR.

## Test rules

- Tests first (Phase 3). Show the failing run before the fix.
- No `.skip`, `.only` or `.todo` in tests; lint and vitest block them.
- An eval that can't run is a failure, never a skip.
- New AI behavior: add a rule to `assertions.ts` with a test, add or update a case in
  `evals/cases/`, then change the prompt.

## Adding an eval case

1. Add `evals/cases/<id>.json` (kind: solid, slanted or false; see existing cases).
2. Record the check output in `evals/recorded/<id>.json`. Until a live AI provider
   exists, write it by hand from what a good answer looks like.
3. `npm run eval -- --case <id>`.

The three current cases are placeholders. The spec calls for about 20 real articles.

## Harness rules learned

Phase 6 adds one or two lines here when a run hits a gotcha. None yet.
