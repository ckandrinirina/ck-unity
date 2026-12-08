---
name: doctor
description: Use when checking whether a Unity project is set up right for Claude Code and the ck workflow — Editor found, bridge connected, Force Text and visible .meta files, ignored generated folders, Smart Merge, Git LFS, orphan or missing .meta files and duplicate GUIDs, leftover one-off editor scripts, test assemblies, CLAUDE.md rules and workflow commands — or when Unity tests, compiles or merges misbehave. Read-only. Argument is an optional Unity project path.
argument-hint: "[<unity-project-path>]"
allowed-tools: Bash(ck-unity *)
effort: low
---

# Doctor — Is This Unity Project Ready for Claude Code?

Read-only. `ck-unity doctor` does every check; this skill turns its rows into what to do.

## RUN

```bash
ck-unity doctor ${ARGUMENTS:+--project "$ARGUMENTS"}
```

Each row is `OK|WARN|FAIL|INFO <check> <detail>`, then `ck-unity doctor: <n> fail, <n> warn`.
It exits 1 when any row is FAIL. Exit 2 means no Unity project was found: say so and stop.

When the `meta-check` row is not OK, also run `ck-unity meta-check` and show its lines.

## REPORT

One table, FAIL first, then WARN; the OK and INFO rows go in one line under it. For each
non-OK row, the fix:

| Check | Fix |
|---|---|
| `editor` | install the version in Unity Hub, or set `UNITY_PATH` to the Editor binary |
| `bridge`, `bridges` | `/ck-unity:setup` (installs or picks one; keeps a single bridge) |
| `force-text`, `meta-files` | in the Editor: *Project Settings → Editor → Asset Serialization → Force Text*; *Version Control → Visible Meta Files* — never by editing `ProjectSettings/*.asset` |
| `gitignore`, `smart-merge`, `lfs`, `claude-md`, `ignore-reads`, `test-asm`, `workflow` | `/ck-unity:setup` |
| `meta-check` ORPHAN | the asset was moved or deleted without its `.meta`: move the `.meta` beside it (`git mv`), or delete it if the asset is gone for good |
| `meta-check` MISSING | open the Editor so Unity imports the file, then commit the `.meta` it writes |
| `meta-check` DUPGUID | a copied `.meta`: delete one copy's `.meta` and let the Editor re-import it with a new GUID; references to that copy must be re-wired |
| `temp-scripts` | delete `Assets/Editor/CkTemp/` contents with their `.meta` once nothing uses them |

`editor-open: yes` is not a problem: it only means `ck-unity test` and `compile` defer to the
bridge on this checkout.

## RULES

- **Read-only** — never fix anything here; name the fix, and `/ck-unity:setup` for those it owns.
- **Never delete or rewrite a `.meta` file** to clear a meta-check row: the person decides,
  because a wrong GUID silently breaks every reference to the asset.
