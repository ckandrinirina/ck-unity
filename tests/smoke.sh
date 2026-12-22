#!/usr/bin/env bash
# tests/smoke.sh — drives bin/ck-unity against throwaway Unity project folders. The Unity
# Editor is a generated stub that answers from $STUB/mode, and `ps` is a stub too, so no Unity
# install is ever needed.
# Bash 3.2, no deps beyond git, awk, sed.

set -uo pipefail

ROOT="$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd -P)"
WORK="$(CDPATH='' cd -- "$(mktemp -d "${TMPDIR:-/tmp}/ck-unity-smoke.XXXXXX")" && pwd -P)"
trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0

ok()   { printf 'ok      %s\n' "$1"; PASS=$((PASS + 1)); }
bad()  { printf 'FAIL    %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        /'; FAIL=$((FAIL + 1)); }
has()  { case "$3" in *"$2"*) ok "$1" ;; *) bad "$1" "expected to contain: $2"$'\n'"got: $3" ;; esac; }
lacks(){ case "$3" in *"$2"*) bad "$1" "expected NOT to contain: $2"$'\n'"got: $3" ;; *) ok "$1" ;; esac; }
eq()   { [ "$2" = "$3" ] && ok "$1" || bad "$1" "expected: $2"$'\n'"got:      $3"; }
gitq() { git -c user.email=t@t -c user.name=t "$@"; }

# ---- stubs ---------------------------------------------------------------------------------
# $STUB/mode: pass | fail | compile | another. The stub is not named Unity: on a
# case-insensitive disk that would also answer `command -v unity`. $STUB/ps: what `ps` prints. Calls are logged.
STUB="$WORK/stub"; mkdir -p "$STUB/bin"
# The host PATH minus every folder with its own `unity` CLI, so no result depends on the machine.
HOSTPATH="$(printf '%s\n' "$PATH" | tr ':' '\n' | while IFS= read -r d; do [ -n "$d" ] && [ ! -x "$d/unity" ] && printf '%s:' "$d"; done)"
HOSTPATH="${HOSTPATH%:}"
cat >"$STUB/bin/UnityStub" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$STUB/calls"
res=""; log=""
while [ $# -gt 0 ]; do
  case "$1" in -testResults) res="$2"; shift ;; -logFile) log="$2"; shift ;; esac
  shift
done
mode="$(cat "$STUB/mode" 2>/dev/null || echo pass)"
case "$mode" in
  pass)
    [ -n "$res" ] && cat >"$res" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<test-run id="2" testcasecount="3" result="Passed" total="3" passed="3" failed="0" inconclusive="0" skipped="0" asserts="0" duration="1.2">
</test-run>
XML
    echo "ok" >"$log"; exit 0 ;;
  fail)
    cat >"$res" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<test-run id="2" testcasecount="3" result="Failed(Child)" total="3" passed="2" failed="1" inconclusive="0"
  skipped="0" asserts="0" duration="1.2">
  <test-suite type="TestFixture" name="ScoreTests" fullname="Game.ScoreTests" result="Failed">
    <test-case id="1" name="Adds" fullname="Game.ScoreTests.Adds" result="Passed" />
    <test-case id="2" name="Caps" fullname="Game.ScoreTests.Caps" result="Failed" duration="0.01">
      <failure>
        <message><![CDATA[  Expected: 100
  But was:  120
]]></message>
      </failure>
    </test-case>
  </test-suite>
</test-run>
XML
    echo "ok" >"$log"; exit 2 ;;
  compile)
    printf 'Assets/Scripts/Score.cs(12,5): error CS1002: ; expected\nScripts have compiler errors.\n' >"$log"; exit 1 ;;
  another)
    echo "It looks like another Unity instance is running with this project open." >"$log"; exit 1 ;;
esac
EOF
cat >"$STUB/bin/ps" <<'EOF'
#!/usr/bin/env bash
cat "$STUB/ps" 2>/dev/null
EOF
chmod +x "$STUB/bin/UnityStub" "$STUB/bin/ps"
export STUB
: >"$STUB/ps"
U() { env HOME="$WORK/home" UNITY_PATH="$STUB/bin/UnityStub" PATH="$STUB/bin:$HOSTPATH" "$ROOT/bin/ck-unity" "$@"; }
mkdir -p "$WORK/home"

# A Unity project inside a git repo: /repo/game.
mkproject() {
  local r="$1"
  mkdir -p "$r/game/ProjectSettings" "$r/game/Assets/Scripts" "$r/game/Assets/Tests/EditMode" "$r/game/Assets/Tests/PlayMode"
  printf 'm_EditorVersion: 6000.0.23f1\nm_EditorVersionWithRevision: 6000.0.23f1 (abc)\n' >"$r/game/ProjectSettings/ProjectVersion.txt"
  printf '%%YAML 1.1\nEditorSettings:\n  m_SerializationMode: 2\n' >"$r/game/ProjectSettings/EditorSettings.asset"
  printf '{ "name": "Game.Tests.EditMode", "references": ["UnityEngine.TestRunner"],\n  "includePlatforms": [ "Editor" ] }\n' >"$r/game/Assets/Tests/EditMode/Game.Tests.EditMode.asmdef"
  printf '{ "name": "Game.Tests.PlayMode", "references": ["UnityEngine.TestRunner"], "includePlatforms": [] }\n' >"$r/game/Assets/Tests/PlayMode/Game.Tests.PlayMode.asmdef"
  echo 'class ScoreTests {}' >"$r/game/Assets/Tests/EditMode/ScoreTests.cs"
  echo 'class JumpTests {}' >"$r/game/Assets/Tests/PlayMode/JumpTests.cs"
  echo 'class Score {}' >"$r/game/Assets/Scripts/Score.cs"
  for m in Scripts Scripts/Score.cs Tests Tests/EditMode Tests/PlayMode Tests/EditMode/ScoreTests.cs Tests/PlayMode/JumpTests.cs \
           Tests/EditMode/Game.Tests.EditMode.asmdef Tests/PlayMode/Game.Tests.PlayMode.asmdef; do
    printf 'fileFormatVersion: 2\nguid: %s\n' "$(printf '%s' "$m" | cksum | cut -d' ' -f1)" >"$r/game/Assets/$m.meta"
  done
  printf '/game/[Ll]ibrary/\n/game/[Tt]emp/\n/game/[Ll]ogs/\n/game/[Uu]ser[Ss]ettings/\n' >"$r/.gitignore"
  (cd "$r" && git init -q -b main . && gitq add -A && gitq commit -qm init)
}
R="$WORK/repo"; mkproject "$R"
P="$R/game"

# ---- detect --------------------------------------------------------------------------------
echo "=== detect ==="
out="$(cd "$R" && U detect)"
has "detect finds the project a level below the repo root" "project: $P" "$out"
has "detect reads the Editor version" "version: 6000.0.23f1" "$out"
has "detect reports the major" "major: 6000" "$out"
has "detect: editor closed" "editor_open: no" "$out"
out="$(cd "$P/Assets/Scripts" && U detect)"
has "detect walks up from a subfolder" "project: $P" "$out"
out="$(cd "$WORK" && mkdir -p empty && cd empty && U detect 2>&1)"; rc=$?
eq "detect outside a project exits 2" 2 "$rc"
has "detect outside a project says why" "no Unity project here" "$out"

# ---- test ----------------------------------------------------------------------------------
echo "=== test ==="
echo pass >"$STUB/mode"; : >"$STUB/calls"
out="$(cd "$P" && U test)"; rc=$?
eq "test: pass exits 0" 0 "$rc"
has "test: one PASS line" "ck-unity test: PASS editmode — 3 passed, 0 skipped of 3" "$out"
has "test: EditMode runs -nographics" "-testPlatform EditMode" "$(cat "$STUB/calls")"
has "test: results under Logs/ck-unity" "$P/Logs/ck-unity/tests-editmode.xml" "$(cat "$STUB/calls")"

echo fail >"$STUB/mode"
out="$(cd "$P" && U test editmode)"; rc=$?
eq "test: failures exit 1" 1 "$rc"
has "test: FAIL line with counts" "FAIL editmode — 1 failed, 2 passed" "$out"
has "test: the failed case and its message" "x Game.ScoreTests.Caps — Expected: 100" "$out"
lacks "test: a passed case is not listed" "ScoreTests.Adds" "$out"

echo compile >"$STUB/mode"
out="$(cd "$P" && U test)"; rc=$?
eq "test: compile errors exit 2" 2 "$rc"
has "test: the C# error is shown" "error CS1002" "$out"

echo another >"$STUB/mode"
out="$(cd "$P" && U test 2>&1)"; rc=$?
eq "test: another instance exits 3" 3 "$rc"
has "test: says to use the bridge" "EDITOR_OPEN" "$out"

echo pass >"$STUB/mode"; : >"$STUB/calls"
printf '/Applications/Unity/Hub/Editor/6000.0.23f1/Unity.app/Contents/MacOS/Unity -projectpath %s -useHub\n' "$P" >"$STUB/ps"
out="$(cd "$P" && U test 2>&1)"; rc=$?
eq "test: an open Editor exits 3 before running" 3 "$rc"
eq "test: Unity is never started while the Editor is open" "" "$(cat "$STUB/calls")"
printf 'Unity -projectPath %s-other\n' "$P" >"$STUB/ps"
out="$(cd "$P" && U test 2>&1)"; rc=$?
eq "test: an Editor on a sibling folder named alike does not block" 0 "$rc"
: >"$STUB/ps"

: >"$STUB/calls"
out="$(cd "$P" && U test --files Assets/Tests/EditMode/ScoreTests.cs Assets/Tests/PlayMode/JumpTests.cs Assets/Scripts/Score.cs)"; rc=$?
eq "test --files: pass exits 0" 0 "$rc"
calls="$(cat "$STUB/calls")"
has "test --files: EditMode filter names the EditMode class" "-testPlatform EditMode -testResults $P/Logs/ck-unity/tests-editmode.xml -logFile $P/Logs/ck-unity/tests-editmode.log -nographics -testFilter (^|\\.)(ScoreTests)(\\.|\$)" "$calls"
has "test --files: PlayMode runs the PlayMode class" "-testPlatform PlayMode" "$calls"
has "test --files: PlayMode filter" "(JumpTests)" "$calls"
lacks "test --files: a file outside a test assembly is not run" "Score)" "$calls"
eq "test --files: two runs" 2 "$(wc -l <"$STUB/calls" | tr -d ' ')"

: >"$STUB/calls"
out="$(cd "$P" && U test --files README.md)"; rc=$?
eq "test --files with no C# file runs nothing" 0 "$rc"
has "test --files with no C# file says so" "nothing to run" "$out"

: >"$STUB/calls"
out="$(cd "$P" && U test all)"
eq "test all runs both platforms" 2 "$(wc -l <"$STUB/calls" | tr -d ' ')"

# ---- compile -------------------------------------------------------------------------------
echo "=== compile ==="
echo pass >"$STUB/mode"
out="$(cd "$P" && U compile)"; rc=$?
eq "compile ok exits 0" 0 "$rc"; has "compile ok line" "ck-unity compile: OK" "$out"
echo compile >"$STUB/mode"
out="$(cd "$P" && U compile)"; rc=$?
eq "compile errors exit 1" 1 "$rc"; has "compile lists the error" "Score.cs(12,5): error CS1002" "$out"

# ---- build ---------------------------------------------------------------------------------
echo "=== build ==="
echo pass >"$STUB/mode"; : >"$STUB/calls"
out="$(cd "$P" && U build Game.Editor.Builds.Mac --target StandaloneOSX)"; rc=$?
eq "build ok" 0 "$rc"
has "build passes the method and target" "-executeMethod Game.Editor.Builds.Mac -logFile $P/Logs/ck-unity/build.log -buildTarget StandaloneOSX" "$(cat "$STUB/calls")"
out="$(cd "$P" && U build 'X;rm -rf /' 2>&1)"; rc=$?
eq "build refuses a non-method" 2 "$rc"

# ---- worktree Library seed -----------------------------------------------------------------
echo "=== seed ==="
mkdir -p "$P/Library/ScriptAssemblies" && echo dll >"$P/Library/ScriptAssemblies/Game.dll"
gitq -C "$R" worktree add -q "$WORK/wt" -b wt
out="$(cd "$WORK/wt/game" && U test)"
has "a worktree without Library/ is seeded from the main checkout" "seeded Library/" "$out"
eq "the seeded Library holds the main checkout's files" dll "$(cat "$WORK/wt/game/Library/ScriptAssemblies/Game.dll" 2>/dev/null)"
out="$(cd "$WORK/wt/game" && U test)"
lacks "an existing Library/ is left alone" "seeded" "$out"

# ---- meta-check ----------------------------------------------------------------------------
echo "=== meta-check ==="
out="$(cd "$P" && U meta-check)"; rc=$?
eq "meta-check clean exits 0" 0 "$rc"; has "meta-check clean" "meta-check: OK" "$out"
rm "$P/Assets/Scripts/Score.cs"
out="$(cd "$P" && U meta-check)"; rc=$?
eq "meta-check with an orphan exits 1" 1 "$rc"
has "meta-check names the orphan" "ORPHAN Assets/Scripts/Score.cs.meta" "$out"
git -C "$R" checkout -q -- game/Assets/Scripts/Score.cs
rm "$P/Assets/Tests/EditMode/ScoreTests.cs.meta"
out="$(cd "$P" && U meta-check)"
has "meta-check names a tracked file without .meta" "MISSING Assets/Tests/EditMode/ScoreTests.cs" "$out"
git -C "$R" checkout -q -- game/Assets
mkdir -p "$P/Assets/Team management"; printf 'fileFormatVersion: 2\nguid: aaaa1111\n' >"$P/Assets/Team management.meta"
printf 'fileFormatVersion: 2\nguid: bbbb2222\n' >"$P/Assets/Team management/A b.cs.meta"; echo x >"$P/Assets/Team management/A b.cs"
out="$(cd "$P" && U meta-check)"
lacks "meta-check: paths with spaces are not duplicate GUIDs" "DUPGUID" "$out"
cp "$P/Assets/Scripts/Score.cs.meta" "$P/Assets/Scripts/Copy.cs.meta"; echo x >"$P/Assets/Scripts/Copy.cs"
out="$(cd "$P" && U meta-check)"
has "meta-check finds a duplicate GUID" "DUPGUID" "$out"
eq "meta-check: one line per duplicated GUID" 1 "$(printf '%s\n' "$out" | grep -c DUPGUID)"
rm -r "$P/Assets/Scripts/Copy.cs" "$P/Assets/Scripts/Copy.cs.meta" "$P/Assets/Team management" "$P/Assets/Team management.meta"

echo "=== meta-check --hook ==="
hook() { printf '{"cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2" | U meta-check --hook 2>&1; }
out="$(hook "$P" "ls Assets")"; rc=$?
eq "hook ignores a command that moves nothing" 0 "$rc"
mv "$P/Assets/Scripts/Score.cs" "$P/Assets/Score.cs"
out="$(hook "$P" "mv Assets/Scripts/Score.cs Assets/Score.cs")"; rc=$?
eq "hook flags an asset moved without its .meta (exit 2)" 2 "$rc"
has "hook names the orphan" "ORPHAN Assets/Scripts/Score.cs.meta" "$out"
mv "$P/Assets/Scripts/Score.cs.meta" "$P/Assets/Score.cs.meta"
out="$(hook "$P" "git mv Assets/Scripts/Score.cs.meta Assets/Score.cs.meta")"; rc=$?
eq "hook is quiet once the .meta moved too" 0 "$rc"
out="$(hook "$WORK" "rm -rf x")"; rc=$?
eq "hook is quiet outside a Unity project" 0 "$rc"
git -C "$R" checkout -q -- game/Assets; rm -f "$P/Assets/Score.cs" "$P/Assets/Score.cs.meta"

# ---- doctor --------------------------------------------------------------------------------
echo "=== doctor ==="
out="$(cd "$P" && U doctor)"; rc=$?
has "doctor: editor found" "OK    editor" "$out"
has "doctor: force text ok" "OK    force-text" "$out"
has "doctor: gitignore ok" "OK    gitignore" "$out"
has "doctor: no bridge warns" "WARN  bridge" "$out"
has "doctor: counts test assemblies" "1 EditMode, 1 PlayMode test assemblies" "$out"
has "doctor: smart merge missing warns" "WARN  smart-merge" "$out"
has "doctor: no CLAUDE.md block warns" "WARN  claude-md" "$out"
has "doctor: summary" "ck-unity doctor: 0 fail" "$out"
has "doctor: points at disk-clean for space" "/ck-tools:disk-clean" "$out"
eq "doctor with warnings only exits 0" 0 "$rc"
printf 'version https://git-lfs.github.com/spec/v1\noid sha256:abc\nsize 9\n' >"$P/Assets/Scripts/Score.cs.meta"
out="$(cd "$P" && U doctor)"
has "doctor: LFS pointer stubs fail" "FAIL  lfs-stubs" "$out"
echo '*.unity filter=lfs diff=lfs merge=lfs -text' >"$R/.gitattributes"
has "doctor: Smart Merge is not asked for scenes kept in LFS" "INFO  smart-merge" "$(cd "$P" && U doctor)"
rm "$R/.gitattributes"
git -C "$R" checkout -q -- game/Assets/Scripts/Score.cs.meta
mkdir -p "$R/tasks" "$R/docs/architecture"; echo 'layout: v7' >"$R/tasks/VERSION.md"
has "doctor: ck-code's v7 layout is recognised" "ck-code (v7 layout)" "$(cd "$P" && U doctor)"
rm -rf "$R/tasks" "$R/docs"
printf '%%YAML 1.1\nEditorSettings:\n  m_SerializationMode: 0\n' >"$P/ProjectSettings/EditorSettings.asset"
out="$(cd "$P" && U doctor)"; rc=$?
has "doctor: mixed serialization fails" "FAIL  force-text" "$out"
eq "doctor with a failure exits 1" 1 "$rc"
mkdir -p "$WORK/home/.claude/plugins"; echo '{"plugins":{"unity@unity-agent-plugin":[{}]}}' >"$WORK/home/.claude/plugins/installed_plugins.json"
out="$(cd "$P" && U doctor)"
has "doctor: the Unity plugin without its CLI warns" "no \`unity\` CLI on PATH" "$out"
printf 'm_EditorVersion: 2022.3.40f1\n' >"$P/ProjectSettings/ProjectVersion.txt"
out="$(cd "$P" && U doctor)"
has "doctor: the Unity plugin on 2022 warns it needs Unity 6" "needs Unity 6.0+" "$out"
has "doctor: missing 2022 editor fails" "FAIL  editor" "$(cd "$P" && env HOME="$WORK/home" UNITY_PATH=/nonexistent PATH="$STUB/bin:$HOSTPATH" "$ROOT/bin/ck-unity" doctor)"

echo
echo "passed: $PASS  failed: $FAIL"
[ "$FAIL" = 0 ]
