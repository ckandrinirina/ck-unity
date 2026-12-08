# ck-unity — Unity Companion Plugin for Claude Code

> Makes a Unity project work with [Claude Code](https://www.anthropic.com/claude-code) and the ck workflow plugins: the right Editor bridge, headless tests and compile checks with a compact result, and guards that keep Claude's hands off scenes, prefabs and `.meta` files. Designed to coexist with [ck-code](https://github.com/ckandrinirina/ck-code), [ck-code-lite](https://github.com/ckandrinirina/ck-code-lite) and [ck-oneshot](https://github.com/ckandrinirina/ck-oneshot) without overlapping them.

The workflow plugins deliver features (design → plan → build → ship) in any language.
Unity's [official Claude Code plugin](https://github.com/Unity-Technologies/unity-agent-plugin)
brings the engine knowledge and drives the Editor. `ck-unity` is the glue: it tells the
workflow how to test and compile a Unity project, and stops the edits that silently break one.

## Skills

| Skill | Purpose |
|---|---|
| [`setup`](./skills/setup/SKILL.md) | Make a Unity project ready in one confirmation. Picks the Editor bridge for its version (Unity's plugin + CLI on Unity 6+, MCP for Unity on 2021.3–2023) and installs it on your yes; writes the Unity rules into `CLAUDE.md`; adds Unity's `.gitignore`, Smart Merge (`UnityYAMLMerge`) and optional Git LFS; keeps `Library/` and `Temp/` out of Claude's reads; creates EditMode/PlayMode test assemblies with one passing test; and records `ck-unity` as the test and build commands of ck-code, ck-code-lite or a ck-oneshot hand-over, with PlayMode declared heavy. Idempotent; never commits. |
| [`doctor`](./skills/doctor/SKILL.md) | Read-only health check: Editor binary, bridge (and clashing bridges), Force Text, visible `.meta` files, ignored generated folders, Smart Merge, large files outside LFS, orphan or missing `.meta` files and duplicate GUIDs, leftover one-off editor scripts, test assemblies, the CLAUDE.md block and the workflow's commands — each with its fix. |
| [`report`](./skills/report/SKILL.md) | Report a bug in ck-unity itself as a GitHub issue on this repo. Home paths, project names, emails and tokens are scrubbed, an existing report is found first, and nothing is filed without your yes. A `PostToolUse` hook spots a crash in ck-unity's own scripts and hands it over automatically. |

## `ck-unity` — the command the workflows run

| Command | What it does |
|---|---|
| `ck-unity test [editmode\|playmode\|all]` | Unity Test Framework in batchmode. One line per platform (`PASS editmode — 42 passed, 0 skipped of 42 (31 s)`), then each failed test with its message. Exit 0 / 1 failures / 2 error (compile errors are listed) / 3 the Editor has this checkout open. |
| `ck-unity test --files <a.cs> …` | Only those test classes, each on the platform its assembly targets — what a task's RED/GREEN run uses. Files outside a test assembly are skipped. |
| `ck-unity compile` | Batchmode import and script compile; the `error CS…` lines. |
| `ck-unity build <Class.Method> [--target <BuildTarget>]` | A player build through the project's own build method. |
| `ck-unity meta-check` | Orphan `.meta` files, tracked assets without one, duplicate GUIDs. |
| `ck-unity doctor` / `detect` / `editor` | The checks behind the skills; the Editor binary for the project's version. |

**Worktrees.** Each parallel builder works in its own worktree, which is a separate Unity
project. On its first run there, `ck-unity` clones the main checkout's `Library/`
(copy-on-write on APFS and reflink file systems), so a worktree does not re-import the
whole project. `CK_UNITY_SEED=0` turns that off.

**The Editor lock.** A batchmode run cannot open a project the Editor has open. On the main
checkout `ck-unity test` exits 3 and says to run the tests through the bridge; worktrees and
the QA lane are other folders and are never blocked.

**Disk space.** Unity is heavy: each Editor version is 10–17 GB with its platform modules, and
each project's `Library/` grows to several GB. `/ck-tools:disk-clean` (ck-tools) frees the
`Library/` of projects idle for 30 days, closed projects' build caches and Unity's
machine-wide caches, and lists the Editor versions and modules no project uses so you can
uninstall them in Unity Hub. `ck-unity doctor` shows the project's `Library/` size.

## Hooks

- **Asset guard** — a `Write` or `Edit` of Unity's serialized YAML (`.unity`, `.prefab`,
  `.asset`, `.mat`, `.anim`, `.controller`, `.meta`, …), of `ProjectVersion.txt`, or of
  `Library/` and `Temp/` is refused in a folder that really is a Unity project, with the way
  to do it instead. C#, `.asmdef`, `.uxml`, `.uss`, `.inputactions` and
  `Packages/manifest.json` stay editable. Off with the *Asset guard* plugin option.
- **`.meta` check** — after a shell `rm`, `mv` or `git rm`/`git mv` in a Unity project, an
  asset moved or deleted without its `.meta` is reported to Claude at once.
- **Update check** — one toast and a row above the prompt when a newer ck-unity is served.

## Install

```bash
# From inside Claude Code
/plugin marketplace add ckandrinirina/ck-code
/plugin install ck-unity@ck-marketplace
```

Then, in the Unity project, run `/ck-unity:setup`. Enable it per project in
`.claude/settings.json` next to your workflow plugin:

```json
{ "enabledPlugins": { "ck-code-lite@ck-marketplace": true, "ck-unity@ck-marketplace": true } }
```

Each clone runs `/ck-unity:setup` once: the Smart Merge driver lives in the clone's own git
config.

## Requirements

- Unity 2021.3 or later, installed through Unity Hub (or `UNITY_PATH`).
- The Unity Test Framework package (in Unity's templates by default).
- git; Git LFS optional. bash 3.2+ (macOS, Linux; Git Bash on Windows).

## License

Proprietary © 2026 ckandrinirina. All rights reserved. Free to install and use; modifying, forking for redistribution or republishing needs written permission. See [LICENSE](LICENSE). Versions released before this license remain under MIT.
