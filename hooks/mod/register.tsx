// ck-unity mod: the plugin's in-process hooks (Claude Code ≥ 2.1.287).
//
// Nothing here is load-bearing: under --bare, --safe-mode or disableAllHooks no mod runs, and
// the skills and bin/ck-unity still do the whole job.
//
//   tool.call     the asset guard: no Write or Edit of Unity's serialized YAML (.unity,
//                 .prefab, .asset, .meta, …), of ProjectVersion.txt, or of Library/ and Temp/,
//                 in a folder that is really a Unity project (ProjectSettings/ProjectVersion.txt)
//   update check  a toast and a row above the prompt when a newer ck-unity is served
//
// Pure rules live in logic.ts.

import type { EngineInterface, Register } from "claude-code";

import { assetGuardReason, candidateRoots, normalize } from "./logic";
import { registerUpdateCheck, startUpdateCheck } from "./update";

let guardOn = true;
let updateOn = true;

// The reason to refuse a write to `filePath`, when it lies in a real Unity project.
async function guardReason($: EngineInterface, filePath: unknown): Promise<string | undefined> {
  if (!guardOn || typeof filePath !== "string" || !filePath) return undefined;
  const path = normalize(filePath, await $.session.cwd());
  for (const c of candidateRoots(path)) {
    const why = assetGuardReason(c.rest);
    if (!why) continue;
    if (await $.fs.exists(`${c.root}/ProjectSettings/ProjectVersion.txt`)) return why;
  }
  return undefined;
}

export const register: Register = (on, options) => {
  guardOn = options.yaml_guard !== false;
  updateOn = options.update_check !== false;
  registerUpdateCheck(on);

  on("session.start", async ($, e, next) => {
    try {
      await startUpdateCheck($, updateOn);
    } catch {
      // The update check never stands in the way of a session.
    }
    return next(e);
  });

  // ---- the asset guard (fails open: a guard that errors never wedges a session) ----

  on("tool.call", { tool: "Write" }, async ($, e, next) => {
    const why = await guardReason($, e.file_path);
    return why ? { deny: why } : next(e);
  }).catch(($, e, next) => next(e));

  on("tool.call", { tool: "Edit" }, async ($, e, next) => {
    const why = await guardReason($, e.file_path);
    return why ? { deny: why } : next(e);
  }).catch(($, e, next) => next(e));
};
