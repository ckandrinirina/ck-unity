---
name: setup
description: Use when a Unity project should be made ready for Claude Code — picking and installing the Editor bridge for its Unity version, writing the Unity rules into CLAUDE.md, ignoring Library/ and Temp/, Smart Merge and Git LFS, test assemblies — or wired into ck-code, ck-code-lite or ck-oneshot so their builds run Unity tests and compile checks; also when /ck-unity:doctor reports something setup fixes, or after cloning a Unity repo that uses ck-unity. Argument is an optional Unity project path.
argument-hint: "[<unity-project-path>]"
allowed-tools: Bash(ck-unity *) Bash(git config *) Bash(git check-ignore *) Bash(git lfs *) Bash(git rev-parse *) Bash(ls *) Bash(mkdir *)
effort: medium
---

# Setup — Make a Unity Project Ready for Claude Code

Sets the project up once, in one confirmation: the Editor bridge, CLAUDE.md, git, read
rules, test assemblies, and the ck workflow's commands. Every write is idempotent: blocks sit
between `ck-unity:start` / `ck-unity:end` markers and a re-run replaces them. Engine knowledge
is not ck-unity's job — the bridge (Unity's own plugin on Unity 6+) brings it.

`ck-unity` (this plugin's `bin/`) does the detecting, testing and checking.

## INPUT

`$ARGUMENTS` — optional path to the Unity project. Default: the project at, above or just
below the current folder.

## PROGRESS TRACKING

Open a task list as the first action — one task per phase (`TaskCreate`; `TodoWrite` only
where the session has no `TaskCreate`) — and update it as each phase starts and ends.

## PHASE 1: DETECT

```bash
ck-unity detect ${ARGUMENTS:+--project "$ARGUMENTS"}
ck-unity doctor ${ARGUMENTS:+--project "$ARGUMENTS"}
```

`detect` exits 2 with no Unity project: say so and stop. Read from its output the version
and major, the Editor binary, `editor_open`, the bridges present (`unity_plugin`,
`unity_cli`, `mcp`) and `workflow`. Also read `Packages/manifest.json` (Test Framework and
Input System packages present?) and whether game scripts already have an `.asmdef`.

`editor: missing` is not a stop: the Editor may be installed elsewhere. Say that `ck-unity
test` needs it and that `UNITY_PATH` names a custom location.

## PHASE 2: PLAN AND CONFIRM

Build the change list from the doctor's WARN/FAIL rows — nothing it reports OK. Then ask with
**one `AskUserQuestion` call** of at most four questions:

1. **Bridge** — only when the doctor's `bridge` row is not OK. Pick the recommendation from
   [bridges.md](../../references/bridges.md) by the major (`≥ 6000` → Unity plugin + CLI,
   else MCP for Unity), as the first option marked *(Recommended)*; the alternative second;
   *Skip* last. When several bridges are present, ask which one to keep instead.
2. **Project files** (`multiSelect`) — each pending item as an option with what it changes:
   CLAUDE.md block, `.gitignore`, Smart Merge (`.gitattributes` + local merge driver), keep
   generated folders out of reads (`.claude/settings.json`), test assemblies.
3. **Git LFS** — only when `git lfs version` works and the doctor's `lfs` row warned, or the
   repo has no LFS lines yet: *Track binaries with LFS* / *Not now*.
4. **Workflow** — only when `workflow` is `ck-code`, `ck-code-lite` or `ck-oneshot` and its
   commands do not run ck-unity yet: *Wire ck-unity in* / *Leave as is*.

A `force-text` or `meta-files` FAIL is never fixed here: those settings live in serialized
`ProjectSettings/*.asset`, which the guard keeps out of text edits. Give the Editor path
(*Project Settings → Editor → Asset Serialization → Force Text*; *Version Control → Visible
Meta Files*) in the report, or set them through the bridge when it is connected.

## PHASE 3: APPLY

Only what was selected, in this order.

### 3.1 Bridge

Follow [bridges.md](../../references/bridges.md) for the chosen bridge. Run a terminal
install command only on the person's yes in Phase 2; a step inside the Editor (a Package
Manager URL, a menu) is theirs — give it exactly. A newly installed Claude Code plugin loads
in a new session: say so.

### 3.2 Project files

Write each block from [project-files.md](references/project-files.md):

- **CLAUDE.md** — the block from [claude-md.md](../../references/claude-md.md), filled from
  Phase 1, in the repository root's `CLAUDE.md`.
- **`.gitignore`**, **`.gitattributes`**, the **merge driver** (`git config`, local — find
  `UnityYAMLMerge` next to the Editor from `ck-unity editor`), **`.claude/settings.json`**
  deny rules (read the file first and merge; never drop an entry).
- **Test assemblies** — the `.asmdef` files and one passing test. When the game scripts have
  no assembly and the person agreed to create one, write it first.

### 3.3 Workflow

Write the commands from [workflow-wiring.md](../../references/workflow-wiring.md) for the
workflow found, and the `.ck-heavy-tests` PlayMode line. Edit only the lines named there.

## PHASE 4: VERIFY AND REPORT

```bash
ck-unity doctor
ck-unity test editmode     # only when the Editor is closed and test assemblies exist
```

`test` exit 3 means the Editor has the project open: run the test through the bridge, or
skip it and say so. Report as one table — item, what changed, file — then the doctor's
remaining rows with what the person does about each (the Editor settings above, a new
session for a new plugin), and the next command of their workflow
(`/ck-code-lite:start`, `/ck-code:design`, `/ck-oneshot:shot`). Nothing is committed: the
files are left for the person's review or `/ck-code-lite:ship` / `/ck-tools:deliver`.

## RULES

- **One confirmation, then only what was chosen** — nothing outside the Phase 2 answers.
- **Never edit a serialized asset, `.meta` or `ProjectSettings/*.asset` by text** — the
  guard refuses it; those changes go through the bridge or the person's Editor.
- **Never install a plugin, package or MCP server without the person's yes** in Phase 2,
  and never pin a bridge package to `#main`.
- **Never run `git lfs migrate`** or anything else that rewrites history.
- **Never commit or push.**
- **Merge, never replace** an existing `.gitignore`, `.gitattributes`, `CLAUDE.md` or
  `.claude/settings.json`: only the marked block, or the missing entries, change.
