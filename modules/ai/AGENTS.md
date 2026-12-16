# AGENTS.md (modules/ai)

Claude Code, Codex, Gemini CLI, Antigravity (agy CLI and apps), Grok and OpenCode share
one setup, wired in `modules/ai/shared/default.nix`:

- **Global instructions:** `shared/instructions/persona.md` + `rtk.md` become one file,
  linked under each harness's own name (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`,
  `~/.gemini/GEMINI.md`, `~/.grok/AGENTS.md`, `~/.config/opencode/AGENTS.md`).
- **MCP:** `shared/mcp.nix` is the only source. `only = [...]` picks harnesses
  (Antigravity follows `gemini`); `"$VAR"` is filled from `.env` at activation and
  `"@HARNESS@"` becomes the harness name.
- **Harness config files are harness-owned:** never symlink them. Set keys from the
  harness module with `ai.merge` (keeps entries nix never wrote) or `ai.own` (nix is
  the only source; used for every MCP list). Semantics are in `shared/merge.sh`. Edits
  made by hand to an `ai.own` key are lost on the next switch.
- **Skills:** `shared/skills.nix` deploys in-repo skills (`shared/skills/<name>/`) and
  the user's own skill repos (`link =`, live symlinks). Third-party skills use their
  upstream installer, normally `npx skills add <repo> -g -y -a claude-code codex`
  (`codex` puts the copy in `~/.agents/skills`, which the other harnesses read). npx's
  lock file is linked to `shared/skills/npx-skills.lock.json`, the inventory: commit its
  diff, and don't turn third-party skills into nix entries.
- Every skill and default-on MCP server costs context in every session: keep both sets lean.
