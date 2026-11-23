{
  lib,
  ai,
  ...
}: {
  # Grok Build CLI; binary from the `grok-build` cask (modules/system/homebrew.nix).
  # Skills: ~/.agents/skills is scanned natively (deployed by ../shared).
  # MCP:    own [mcp_servers] (own Paprika identity); ~/.claude.json compat is off.
  # ~/.grok/config.toml is CLI-owned (installer, marketplace, plugins, hints,
  # /settings): never link it, only merge the keys below.

  # Native global instructions. compat.claude.agents = false stops the same
  # content loading a second time from ~/.claude/CLAUDE.md.
  home.file.".grok/AGENTS.md".source = ai.agentsMd;

  # config.toml rather than GROK_* env vars so IDE/ACP launches see it too
  home.activation.setupGrok = lib.hm.dag.entryAfter ["writeBoundary"] (lib.concatStrings [
    (ai.merge "toml" ".grok/config.toml" "compat" {
      claude = {
        agents = false; # ~/.grok/AGENTS.md is linked natively
        skills = false; # Claude-only + claude.ai synced/ skills; portable ones come via ~/.agents/skills
        hooks = false; # herdr already lives in ~/.grok/hooks (it fired twice)
        mcps = false; # own [mcp_servers] below, not Claude's
      };
    })
    (ai.own "toml" ".grok/config.toml" "mcp_servers" ai.mcp.grok)
    # No plugins: superpowers is OpenCode-only
    (ai.merge "toml" ".grok/config.toml" "plugins" {enabled = [];})
    # The grok-build cask owns the binary (first on PATH): upgrade with
    # `brew upgrade --cask grok-build`. Stop the self-updater refreshing an
    # unused ~/.grok/bin copy that /opt/homebrew/bin/grok shadows anyway.
    (ai.merge "toml" ".grok/config.toml" "cli" {auto_update = false;})
  ]);
}
