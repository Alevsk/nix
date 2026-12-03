# AGENTS.md

nix-darwin + standalone Home Manager flake for one Mac (aarch64-darwin). Layout,
package policy and theming are in README.md; this file covers what you need to
change things safely.

## Build and verify

- Flakes only see git-tracked files: `git add` (or `git add -N`) new files before building.
- User config: `home-manager build --flake .#alevsk`; dry-run the activation with
  `home-manager switch --flake .#alevsk -n`.
- System config: `darwin-rebuild build --flake .#cloud`.
- Format with `make fmt` (alejandra); `make check` runs fmt-check and `nix flake check`
  (evaluates and builds both `home` and `darwin` without `sudo`).
- Sudo-free debugging: `make dry-run` (builds `./result-home` + `./result-system`,
  diffs closures, dry-runs HM activation), `make diff-activate` (diffs root darwin
  activation script), `make brew-check` (checks Homebrew without `sudo`).
- Switch logs (`rebuild-*`, `nix-upgrade`) are teed to
  `~/.local/state/nix-rebuild/last.log` so root-activation failures can be inspected
  without re-running `sudo`.
- Build or dry-run to verify, then leave `home-manager switch` and
  `sudo darwin-rebuild switch` to the user unless asked.

## Conventions

- Keep package lists alphabetized (`modules/system/packages.nix`, brews and casks in
  `modules/system/homebrew.nix`). Nix for CLI tools, Homebrew for GUI apps.
- Tools in neither nixpkgs nor brew: a `setup/install-<tool>.sh` next to the module, run
  from `home.activation` with `$DRY_RUN_CMD` (see `modules/ai/paprika`).
- Secrets live in `~/nix/.env` (template: `.env.example`), never in nix files or the store.
- Commits use conventional style: `feat(ai): ...`, `chore: ...`, `refactor: ...`.

## Activation gotchas

- All `home.activation` snippets run in one shell. Never `export` at the top level of a
  snippet; wrap it in `( ... )`. A leaked `/usr/bin` ahead of Home Manager's PATH makes
  linkGeneration call BSD `find` and the whole switch fails.
- Honor dry runs: prefix commands with `$DRY_RUN_CMD`, or check `[[ -v DRY_RUN ]]`.
- The userland is BSD (`sed -i ''`, no `find -printf`); inside activation, prefer
  nix-provided tools.

## AI harnesses (modules/ai)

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
