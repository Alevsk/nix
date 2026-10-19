{
  lib,
  ai,
  ...
}: {
  home.file.".codex/AGENTS.md".source = ai.agentsMd;

  # ~/.codex/config.toml is also written by Codex: merge [mcp_servers] only
  # (tomlkit keeps comments and unmanaged tables such as node_repl, hooks).
  home.activation.setupCodex =
    lib.hm.dag.entryAfter ["writeBoundary"]
    (ai.merge "toml" ".codex/config.toml" "mcp_servers" ai.mcp.codex);
}
