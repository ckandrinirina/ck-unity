# Project files `/ck-unity:setup` writes

`{p}` is the Unity project's path from the repository root with a trailing slash, empty when
the project is the repository root. Every block sits between `ck-unity:start` / `ck-unity:end`
markers so a re-run replaces it instead of adding a second copy.

## `.gitignore` (repository root)

Add only the lines `git check-ignore` shows are not ignored yet:

```gitignore
# ck-unity:start
/{p}[Ll]ibrary/
/{p}[Tt]emp/
/{p}[Oo]bj/
/{p}[Bb]uild/
/{p}[Bb]uilds/
/{p}[Ll]ogs/
/{p}[Uu]ser[Ss]ettings/
/{p}[Mm]emoryCaptures/
/{p}[Rr]ecordings/
/{p}.vs/
/{p}*.csproj
/{p}*.sln
*.pidb.meta
*.pdb.meta
*.mdb.meta
sysinfo.txt
crashlytics-build.properties
# ck-unity:end
```

## `.gitattributes` (repository root)

Smart Merge for Unity's YAML, always:

```gitattributes
# ck-unity:start
*.unity      merge=unityyamlmerge eol=lf
*.prefab     merge=unityyamlmerge eol=lf
*.asset      merge=unityyamlmerge eol=lf
*.meta       merge=unityyamlmerge eol=lf
*.mat        merge=unityyamlmerge eol=lf
*.anim       merge=unityyamlmerge eol=lf
*.controller merge=unityyamlmerge eol=lf
# ck-unity:end
```

Git LFS lines, only when `git lfs version` works **and** the person chose LFS:

```gitattributes
# ck-unity-lfs:start
*.png filter=lfs diff=lfs merge=lfs -text
*.psd filter=lfs diff=lfs merge=lfs -text
# … one line per extension below
# ck-unity-lfs:end
```

Extensions, one line each (gitattributes takes one pattern per line): images `png jpg jpeg
psd tga tif tiff exr hdr`, models `fbx obj blend max ma mb`, audio and video `wav mp3 ogg aif
aiff mp4 mov webm`, other binaries `ttf otf unitypackage zip so a bundle`. Then
`git lfs install --local`. LFS applies to files added from now on;
moving files already in history needs `git lfs migrate import`, which rewrites history — name
it, never run it.

## The merge driver (`.git/config`, per clone)

```bash
git config merge.unityyamlmerge.name "Unity SmartMerge (UnityYAMLMerge)"
git config merge.unityyamlmerge.driver "'<yamlmerge>' merge -p %O %B %A %A"
git config merge.unityyamlmerge.recursive binary
```

`<yamlmerge>` is the Editor's `UnityYAMLMerge`: on macOS
`<Unity.app>/Contents/Tools/UnityYAMLMerge`, elsewhere `<Editor>/Data/Tools/UnityYAMLMerge`
(`.exe` on Windows). Local config is not shared: each clone runs `/ck-unity:setup` once, and
the README's setup line should say so.

## `.claude/settings.json` (repository root) — keep generated folders out of reads

Merge into `permissions.deny` (keep every existing entry):

```json
"Read(./{p}Library/**)", "Read(./{p}Temp/**)", "Read(./{p}obj/**)",
"Read(./{p}Build/**)", "Read(./{p}Builds/**)", "Read(./{p}UserSettings/**)"
```

`Logs/` stays readable: `ck-unity` writes its logs and results there.

## Test assemblies (when `ck-unity doctor` reports `test-asm` WARN)

Needs `com.unity.test-framework` in `Packages/manifest.json` (Unity's templates have it; if
absent, it is a package to add, which the person approves). Tests cannot reference the
default `Assembly-CSharp`: when the game scripts have no `.asmdef`, propose
`{p}Assets/Scripts/{Product}.asmdef` (`{ "name": "{Product}", "rootNamespace": "{Product}" }`),
named in the confirmation, since it changes how the game compiles.

`{p}Assets/Tests/EditMode/{Product}.Tests.EditMode.asmdef`:

```json
{
  "name": "{Product}.Tests.EditMode",
  "rootNamespace": "{Product}.Tests",
  "references": ["UnityEngine.TestRunner", "UnityEditor.TestRunner", "{Product}"],
  "includePlatforms": ["Editor"],
  "excludePlatforms": [],
  "overrideReferences": true,
  "precompiledReferences": ["nunit.framework.dll"],
  "autoReferenced": false,
  "defineConstraints": ["UNITY_INCLUDE_TESTS"]
}
```

`{p}Assets/Tests/PlayMode/{Product}.Tests.PlayMode.asmdef`: the same with `.PlayMode`, no
`UnityEditor.TestRunner` and `"includePlatforms": []`. Drop `"{Product}"` from `references`
when there is no game assembly.

One test per assembly, so the runner is proven before a build depends on it —
`{p}Assets/Tests/EditMode/TestRunnerTests.cs`:

```csharp
using NUnit.Framework;

namespace {Product}.Tests
{
    public class TestRunnerTests
    {
        [Test]
        public void RunnerExecutesEditModeTests() => Assert.That(1 + 1, Is.EqualTo(2));
    }
}
```

Unity writes the `.meta` files when the Editor next imports; `ck-unity test` imports first.
