{
  config,
  lib,
  pkgs,
  ...
}: let
  # Single global instructions file (AGENTS.md standard), linked under each
  # harness's native filename: CLAUDE.md, AGENTS.md, GEMINI.md
  agentsMd = pkgs.writeText "AGENTS.md" (lib.concatMapStringsSep "\n" builtins.readFile [
    ./instructions/persona.md
    ./instructions/rtk.md
  ]);

  # Agent Skills (agentskills.io spec) rendered per harness dir
  skills = import ./skills.nix {
    inherit lib;
    home = config.home.homeDirectory;
    link = config.lib.file.mkOutOfStoreSymlink;
  };

  # MCP servers rendered per harness: mcp.<harness>.<server>
  mcp = import ./mcp.nix {
    inherit lib;
    home = config.home.homeDirectory;
  };

  # Key-level merge into harness-owned config files (never symlinked: the
  # harnesses rewrite them). Semantics in merge.sh.
  aiMerge = pkgs.writeShellApplication {
    name = "ai-merge";
    runtimeInputs = [pkgs.jq (pkgs.python3.withPackages (p: [p.tomlkit]))];
    text = builtins.readFile ./merge.sh;
  };

  # Activation snippet: set top-level `key` of ~/`file` (json|toml) to `value`.
  # merge keeps entries nix never wrote; own drops them (nix is the only source);
  # replace is merge without deep-merging the entries it sets.
  # The store only ever holds "$VAR" placeholders. A failure warns instead of
  # aborting the rest of the activation (HM runs it under `set -e`).
  mergeWith = mode: fmt: file: key: value: let
    desired = pkgs.writeText "ai-merge-${key}.json" (builtins.toJSON value);
  in ''
    ${aiMerge}/bin/ai-merge ${fmt} "$HOME/${file}" '${key}' ${desired} ${mode} \
      || echo "warning: ai-merge failed for ~/${file} .${key}" >&2
  '';
  merge = mergeWith "merge";
  own = mergeWith "own";
  # merge, but the entries set are replaced whole (no deep merge): nested keys
  # dropped from nix disappear from the file too
  replace = mergeWith "replace";
in {
  _module.args.ai = {inherit agentsMd skills mcp merge own replace;};

  # npx skills writes its global lock through this link: the repo file is the
  # inventory of npx-installed skills (git shows every add/remove/update)
  home.file =
    skills.files
    // {
      ".agents/.skill-lock.json".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nix/modules/ai/shared/skills/npx-skills.lock.json";
    };
}
