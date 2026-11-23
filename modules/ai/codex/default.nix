{
  lib,
  ai,
  ...
}: {
  home.file.".codex/AGENTS.md".source = ai.agentsMd;

  # ~/.codex/config.toml is also written by Codex: set these tables only
  # (tomlkit keeps comments and unmanaged tables such as hooks).
  home.activation.setupCodex = lib.hm.dag.entryAfter ["writeBoundary"] (lib.concatStrings [
    (ai.own "toml" ".codex/config.toml" "mcp_servers" ai.mcp.codex)
    # No plugins: the Codex desktop app (ChatGPT.app) wrote these and its
    # servers, and re-adds them if reinstalled
    (ai.own "toml" ".codex/config.toml" "plugins" {})
    (ai.own "toml" ".codex/config.toml" "marketplaces" {})
  ]);
}
