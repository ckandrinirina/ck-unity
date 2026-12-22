# Changelog

All notable changes to ck-unity are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.2] — 2026-12-22

### Fixed
- **tests**: the smoke suite no longer depends on the machine it runs on — it drops from PATH every folder with its own `unity` CLI, so `doctor: the Unity plugin without its CLI warns` passes where the Unity plugin's CLI is installed.

## [1.2.1] — 2026-12-22

### Fixed
- **setup**: skips its task list when the session has neither `TaskCreate` nor `TodoWrite` — the default on Claude 5 models, Opus/Sonnet 5.6 included — instead of searching for them.

## [1.2.0] — 2026-12-17 (LTS)

Long-term-support release: the skills rewritten for current Claude models. No behaviour change.

### Changed
- **all skills and agents**: each RULES block is one line per rule, pointing to the phase that states it; incident histories became one-clause reasons; and CRITICAL, HARD GATE, STOP and bold-caps emphasis became plain imperatives, which current models follow without over-reacting. Every rule, gate, command, heading, link and output format is unchanged (skills + agents 13.3 → 13.1 KB).

## [1.1.0] — 2026-12-09 (LTS)

Long-term-support release: the marketplace-wide clean-up of what every session and every run pays for. No behaviour change beyond what is listed.

### Changed
- **all skills**: every description is now 250 characters or fewer (1,408 → 741 characters in total). Descriptions load into every session, and past Claude Code's listing budget they are dropped altogether, which stops a skill from starting on a plain-language request. The triggers stay; the argument lists moved out, since `argument-hint` already carries them.

## [1.0.1] — 2026-12-08

### Fixed
- **meta-check**: a path with spaces no longer reads as a duplicate GUID (a real project showed 62 duplicates where there was 1), and the missing-.meta scan runs in one pass (44 s to 0.5 s on 9,000 tracked files).
- **doctor**: fails on Git LFS pointer stubs checked out without git-lfs (the Editor would import them and write new GUIDs), and on an LFS repo with git-lfs missing; does not ask for Smart Merge when scenes are stored in Git LFS; recognises ck-code's v7 layout (`tasks/`, `docs/architecture/`) for the workflow row.

## [1.0.0] — 2026-12-08

### Added
- **setup**: makes a Unity project ready for Claude Code in one confirmation — the Editor bridge for its version (Unity's official plugin + CLI on Unity 6+, MCP for Unity on 2021.3–2023), the Unity rules in `CLAUDE.md`, Unity's `.gitignore`, Smart Merge, optional Git LFS, read rules that keep `Library/` and `Temp/` out of context, EditMode/PlayMode test assemblies with one passing test, and the test and build commands of ck-code, ck-code-lite or a ck-oneshot hand-over, with PlayMode tests declared heavy.
- **doctor**: read-only health check of the same, plus orphan or missing `.meta` files, duplicate GUIDs, leftover one-off editor scripts, and the project's `Library/` size with a pointer to `/ck-tools:disk-clean`.
- **`ck-unity`**: `test` (batchmode Unity Test Framework with a compact pass/fail summary, `--files` for a task's own test classes per platform), `compile`, `build`, `meta-check`, `doctor`, `detect`, `editor`. Exits 3 when the Editor has the checkout open. Seeds a worktree's `Library/` from the main checkout.
- **report**: files a bug in ck-unity itself on this repo, scrubbed and only on the user's yes; the shared crash-spotting hook hands crashes in its own scripts over to it.
- **Hooks**: the asset guard (no text edits of scenes, prefabs, assets, `.meta` files, `ProjectVersion.txt`, `Library/` or `Temp/`), the `.meta` check after shell moves and deletes, and the update check.
