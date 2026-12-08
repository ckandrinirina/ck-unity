# The CLAUDE.md block

`/ck-unity:setup` writes this block into the repository's `CLAUDE.md` (created if absent),
between the markers, filling `{…}`. A re-run replaces only what sits between the markers;
text the person wrote outside them is never touched. Keep it short: it loads every session.

```markdown
<!-- ck-unity:start -->
## Unity project

Unity {version} project at `{project}`. Editor bridge: {bridge}.

- **Scenes, prefabs, ScriptableObjects, materials and `.meta` files are never edited as
  text** (the ck-unity guard refuses it). Change them through the Editor bridge, or name the
  exact Editor steps for the person.
- **Move, rename or delete an asset together with its `.meta`** (`git mv` both), or do it
  through the bridge. Never create a `.meta` yourself: Unity writes it on import.
- **Use only APIs that exist in Unity {version}.** Check the version's Scripting API before
  using one you are unsure of. Prefer `FindFirstObjectByType` / `FindAnyObjectByType` over
  the deprecated `FindObjectOfType`; {input-system}.
- **One `MonoBehaviour` or `ScriptableObject` per file, its class named as the file.**
  Prefer `[SerializeField] private` fields wired in the Inspector over `GetComponent` /
  `Find` at runtime; never call those in `Update`.
- **Editor-only code** lives under an `Editor/` folder or an Editor-platform `.asmdef`;
  elsewhere wrap it in `#if UNITY_EDITOR`.
- **A one-off editor script** goes in `Assets/Editor/CkTemp/` and is deleted, with its
  `.meta`, before the task ends.
- **After a script change the Editor recompiles and reloads**: a bridge call may fail while
  it does. Wait for it, then retry; never loop on it.
- **Tests**: Unity Test Framework (NUnit). Logic tests are EditMode, in `{editmode-dir}`;
  anything needing a scene, physics or frames is PlayMode, in `{playmode-dir}`. Run them
  with `ck-unity test` (`--files <test.cs>…` for a few), compile with `ck-unity compile`.
  Both need the Editor closed on this checkout (exit 3 says so): with it open, run tests
  through the bridge instead.
- Never read `Library/`, `Temp/` or `obj/`: they are generated.
- No `#pragma warning disable`; log a failed precondition with `Debug.LogError`, never skip it
  silently.
<!-- ck-unity:end -->
```

`{input-system}`: when `Packages/manifest.json` lists `com.unity.inputsystem`, write
"read input through the Input System package, not `UnityEngine.Input`"; otherwise "this
project reads input through `UnityEngine.Input`".
