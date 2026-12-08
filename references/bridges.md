# Editor bridges — which one, and how it is installed

A bridge lets Claude drive the open Unity Editor: read the console, create and change
GameObjects, scenes and prefabs, run tests, enter Play Mode. ck-unity does not ship one; it
picks the right one for the project's Unity version and checks that it is there. **One bridge
per project**: several can clash inside the Editor.

Checked 2026-12 (re-check with `ck-code:researcher` or the web when a row looks stale).

| Unity | Bridge | Why |
|---|---|---|
| 6.0+ | **Unity's official Claude Code plugin** + the **Unity CLI** | First-party, free, no Python. Skills only: its Editor skills call the `unity` CLI, which talks to the open Editor. Unity's 29+ skills also carry the engine knowledge ck-unity leaves to it. |
| 2021.3 – 2023.x | **MCP for Unity** (CoplayDev, MIT) | The most used community MCP server; supports 2021.3 LTS to 6.x. Needs Python 3.10+ and `uv`. |
| any, as an alternative | **Unity-MCP** (IvanMurzak, Apache-2.0) | No Python; has a test-run and an isolated-screenshot tool. Unity 2022.3+. |

Do **not** set up the MCP server in `com.unity.ai.assistant` ("Unity MCP"): Unity deprecated it
in favour of the CLI. If `ck-unity detect` lists it, offer `claude mcp remove <name>`.

## Unity 6+: official plugin and CLI

Installing a plugin and a marketplace is the person's call: show the commands and run the
terminal form only on their yes.

```
/plugin marketplace add Unity-Technologies/unity-agent-plugin
/plugin install unity@unity-agent-plugin
```

Terminal form, project scope (shared through `.claude/settings.json`):
`claude plugin install unity@unity-agent-plugin --scope project` (after
`claude plugin marketplace add Unity-Technologies/unity-agent-plugin`).

The Unity CLI comes with a current Unity Hub. In the project, with the Editor open:
`unity pipeline install`, then `unity status` should report the Editor connected. A new
Claude Code session is needed for the plugin's skills to load.

Sources: unity.com/blog/unity-plugin-for-claude-code, docs.unity.com/en-us/ai/unity-plugin/claude-code.md,
github.com/Unity-Technologies/unity-agent-plugin.

## Unity 2021.3 – 2023: MCP for Unity

1. Package Manager → *Add package from git URL*, pinned to a release tag:
   `https://github.com/CoplayDev/unity-mcp.git?path=/MCPForUnity#<tag>` — the latest tag from
   its GitHub releases (never `#main` in a shared project). Or OpenUPM
   `com.coplaydev.unity-mcp`.
2. In the Editor: *Window → MCP for Unity → Configure All Detected Clients*, which writes the
   Claude Code entry. Start the server from that window after each Editor restart.

Adding the package edits `Packages/manifest.json`: that is a project change the person
approves like any other. Source: github.com/CoplayDev/unity-mcp.

## Unity-MCP (alternative)

`npm i -g unity-mcp-cli`, then `unity-mcp-cli setup-mcp claude-code <project>`; or OpenUPM
`com.ivanmurzak.unity.mcp`. Node 22.14+. A project path with spaces has been reported to
fail. Source: github.com/IvanMurzak/Unity-MCP.
