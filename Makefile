SHELL := /bin/bash
LOG_DIR := $(HOME)/.local/state/nix-rebuild
LOG_FILE := $(LOG_DIR)/last.log
HM_CURRENT := $(HOME)/.local/state/home-manager/gcroots/current-home

.PHONY: help fmt fmt-check check build-home build-system build-all dry-run diff-activate brew-check \
        rebuild-system rebuild-home rebuild-all nix-update nix-upgrade nix-gc

# Default target
help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

fmt: ## Format nix files with alejandra
	alejandra .

fmt-check: ## Check formatting (no changes)
	alejandra -c .

check: fmt-check ## Run fmt-check and nix flake check for HM + Darwin (no sudo)
	nix flake check --show-trace

build-home: ## Build home-manager configuration into ./result-home (no sudo)
	nix build .#homeConfigurations.alevsk.activationPackage -o result-home --show-trace

build-system: ## Build Darwin system configuration into ./result-system (no sudo)
	nix build .#darwinConfigurations.cloud.system -o result-system --show-trace

build-all: build-home build-system ## Build both home and system configs without switching (no sudo)

dry-run: build-all ## Preview HM + Darwin closure diffs and HM dry-run (no sudo)
	@echo "=== Home Manager closure diff ==="
	@if [ -e "$(HM_CURRENT)" ]; then nix store diff-closures "$(HM_CURRENT)" ./result-home; else echo "(no current-home gcroot)"; fi
	@echo ""
	@echo "=== Darwin system closure diff ==="
	@if [ -e /run/current-system ]; then nix store diff-closures /run/current-system ./result-system; else echo "(no /run/current-system)"; fi
	@echo ""
	@echo "=== Home Manager activation dry-run ==="
	home-manager switch --flake .#alevsk -n --show-trace

diff-activate: build-system ## Diff root darwin activation script vs current system (no sudo)
	@diff -u /run/current-system/activate ./result-system/activate || true

brew-check: ## Check missing Homebrew brews/casks against the evaluated Brewfile (no sudo)
	@HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --no-upgrade --verbose --file=<(nix eval --raw .#darwinConfigurations.cloud.config.homebrew.brewfile) || true

rebuild-home: ## Rebuild and switch home-manager configuration (logged)
	@mkdir -p "$(LOG_DIR)"
	@set -o pipefail; home-manager switch --flake .#alevsk --show-trace 2>&1 | tee "$(LOG_FILE)"

rebuild-system: build-system ## Build without sudo, then switch Darwin system (logged)
	@mkdir -p "$(LOG_DIR)"
	@sudo -v
	@set -o pipefail; sudo darwin-rebuild switch --flake .#cloud --show-trace 2>&1 | tee "$(LOG_FILE)"

rebuild-all: build-all ## Build both without sudo, then switch HM and Darwin (logged)
	@mkdir -p "$(LOG_DIR)"
	@sudo -v
	@set -o pipefail; (home-manager switch --flake .#alevsk --show-trace && sudo darwin-rebuild switch --flake .#cloud --show-trace) 2>&1 | tee "$(LOG_FILE)"

nix-update: ## Update flake inputs
	nix flake update

nix-upgrade: ## Update lockfile, build both without sudo, show diffs, then switch (logged)
	@mkdir -p "$(LOG_DIR)"
	@set -o pipefail; ( \
		nix flake update && \
		$(MAKE) build-all || { echo ""; echo "Build failed before switching anything. Revert lockfile with: git checkout -- flake.lock" >&2; exit 1; } \
	) 2>&1 | tee "$(LOG_FILE)"
	@echo "=== Home Manager closure diff ===" | tee -a "$(LOG_FILE)"
	@if [ -e "$(HM_CURRENT)" ]; then nix store diff-closures "$(HM_CURRENT)" ./result-home 2>&1 | tee -a "$(LOG_FILE)"; fi
	@echo "=== Darwin system closure diff ===" | tee -a "$(LOG_FILE)"
	@if [ -e /run/current-system ]; then nix store diff-closures /run/current-system ./result-system 2>&1 | tee -a "$(LOG_FILE)"; fi
	@sudo -v
	@set -o pipefail; (home-manager switch --flake .#alevsk --show-trace && sudo darwin-rebuild switch --flake .#cloud --show-trace) 2>&1 | tee -a "$(LOG_FILE)"

nix-gc: ## Garbage collect old generations
	nix-collect-garbage -d
