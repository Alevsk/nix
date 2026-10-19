{
  lib,
  ai,
  ...
}: {
  # Gemini's default context filename; content is the shared AGENTS.md
  home.file.".gemini/GEMINI.md".source = ai.agentsMd;

  home.activation.setupGemini = lib.hm.dag.entryAfter ["writeBoundary"] (lib.concatStrings (
    # Same servers for Gemini CLI (settings.json), agy CLI and both Antigravity apps
    # (mcp_config.json); only the remote-server field names differ
    [(ai.merge "json" ".gemini/settings.json" "mcpServers" ai.mcp.gemini)]
    ++ map (f: ai.merge "json" ".gemini/${f}/mcp_config.json" "mcpServers" ai.mcp.antigravity) [
      "config"
      "antigravity"
      "antigravity-ide"
    ]
    # agy/Antigravity plugins (harness-owned): retire superpowers, keep the rest
    ++ [(ai.merge "json" ".gemini/config/config.json" "plugins" {superpowers.enabled = false;})]
  ));
}
