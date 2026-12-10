# Chew On It: repo rules

Phone app that turns what you read into your own reflections, saved to your own
Notion or Google Drive. Product vision lives in Notion ("Second brain app: one-page
spec"); build specs live here, next to the code.

## How to work

Use the `superset-coding-workflow` skill for every change. This file is its Phase 2
input: commands, rules and gotchas.

## Commands

| What | Command | When |
|---|---|---|
| Everything | `npm run verify` | Before saying a change is done. Paste its summary in the PR. |
| Tests touching changed files | `npm run test:changed` | After each small change (Phase 4). |
| One test file | `npx vitest run path/to/file.test.ts` | While fixing one failure. |
| Type check | `npm run typecheck` | |
| Lint | `npm run lint` | |
| AI evals | `npm run eval` (`-- --case <id>` for one) | After any prompt or check-step change. |
| Secret scan | `npm run secrets:scan` | Runs inside verify. |

`npm install` also turns on the pre-push hook (`.githooks/pre-push`), which runs
`npm run verify`. CI runs the same command on every PR.

## Layout

- `src/engine/`: the engine, no screens. `note.ts` is the reflection note format.
- `evals/`: AI checks. `cases/` holds test articles, `recorded/` holds saved check
  outputs, `assertions.ts` holds the rules every output must meet.
- `scripts/`: verify and secret scan.
- Later: `app/` (Expo) and `server/` (news feed).

## Invariants

- No API keys or tokens in the repo, ever. Keys live in the phone's secure storage.
- The check step shows evidence, never a verdict (`no-verdict` rule in `evals/assertions.ts`).
- The app never writes the user's reflection. `renderNote` refuses an empty one.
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
