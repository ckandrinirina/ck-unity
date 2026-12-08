# Wiring ck-unity into the ck workflow plugins

The workflow plugins run whatever their recorded commands say. A Unity project has no manifest
they recognise, so `/ck-unity:setup` records the commands for them, once. Every command runs
from the repository root; `ck-unity` finds the Unity project below it.

`{play-glob}` is the PlayMode test folders as globs from the repo root, one per PlayMode test
assembly found (`game/Assets/Tests/PlayMode/**/*.cs`).

## ck-code-lite (and a ck-oneshot hand-over) — `_ck-code-lite/docs/ARCHITECTURE.md`

Replace the `## Commands` lines with:

```markdown
## Commands
- test: ck-unity test editmode
- test-one: ck-unity test --files {files}
- build: ck-unity compile
- lint: (none)
- test-e2e: ck-unity test playmode
```

## ck-code — `_ck-code/docs/architecture/dev-guide.md`

Under `## Testing` (create it if absent), replace the test lines with:

```markdown
- Unit (EditMode): `ck-unity test editmode`
- Run a subset: `ck-unity test --files {files}`
- End-to-end (PlayMode): `ck-unity test playmode`
- Compile check: `ck-unity compile`
```

## Both — `.ck-heavy-tests` at the repository root

PlayMode tests start frames, scenes and physics: heavy. Declare them so builds run only the
spec a task wrote and `ship` runs the suite once per PR:

```
playmode: {play-glob} | ck-unity test --files {files}
```

Append the line when the file exists without a `playmode:` line; never touch other lines.

## Concurrency

Each parallel builder works in its own worktree, which is a separate Unity project copy: it
gets the main checkout's `Library/` cloned on its first `ck-unity` run, and runs its own
batchmode Editor (1–3 GB of memory each). Say so when the plan has waves wider than two.

## The Editor lock

A batchmode run cannot open a project an Editor has open, so on the main checkout
`ck-unity test` and `compile` exit 3 while the person's Editor is open. Worktrees and the
QA lane are other folders and are never blocked. On exit 3 in the main checkout: run the
tests through the bridge, or ask the person to close the Editor.
