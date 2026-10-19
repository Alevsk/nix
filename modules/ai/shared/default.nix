{
  config,
  lib,
  pkgs,
  ...
}: let
  # Subdirectory names of a path (one per skill)
  dirsIn = d: builtins.attrNames (lib.filterAttrs (_: t: t == "directory") (builtins.readDir d));

  # Single global instructions file (AGENTS.md standard), linked under each
  # harness's native filename: CLAUDE.md, AGENTS.md, GEMINI.md
  agentsMd = pkgs.writeText "AGENTS.md" (lib.concatMapStringsSep "\n" builtins.readFile [
    ./instructions/persona.md
    ./instructions/rtk.md
  ]);

  # Portable Agent Skills (agentskills.io spec)
  skillsRoot = ./skills;
  portableSkills = dirsIn skillsRoot;

  # One home.file entry per skill so harness-written/third-party skills
  # (npx skills, claude.ai synced/) can live alongside in the same dir
  mkSkills = prefix: root: names:
    lib.listToAttrs (map (n:
      lib.nameValuePair "${prefix}/${n}" {
        source = root + "/${n}";
        recursive = true;
      })
    names);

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
  # The store only ever holds "$VAR" placeholders. A failure warns instead of
  # aborting the rest of the activation (HM runs it under `set -e`).
  merge = fmt: file: key: value: let
    desired = pkgs.writeText "ai-merge-${key}.json" (builtins.toJSON value);
  in ''
    ${aiMerge}/bin/ai-merge ${fmt} "$HOME/${file}" '${key}' ${desired} \
      || echo "warning: ai-merge failed for ~/${file} .${key}" >&2
  '';
in {
  _module.args.ai = {inherit dirsIn agentsMd skillsRoot portableSkills mkSkills mcp merge;};

  # ~/.agents/skills is read natively by Codex, Gemini CLI, OpenCode and Grok.
  # Claude Code does not scan it; the claude module mirrors these into ~/.claude/skills.
  home.file = mkSkills ".agents/skills" skillsRoot portableSkills;
}
