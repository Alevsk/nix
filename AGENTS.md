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

Work under `modules/ai` loads `modules/ai/AGENTS.md` (shared AI-harness setup).
