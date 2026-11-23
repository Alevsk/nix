{
  lib,
  ai,
  ...
}: {
  # Gemini's default context filename; content is the shared AGENTS.md
  home.file.".gemini/GEMINI.md".source = ai.agentsMd;

  # agy CLI and the Antigravity apps only discover ~/.gemini/config/skills: point
  # them at the shared dir too, so they see the same skills (npx ones included)
  home.file.".gemini/config/skills.json".text = builtins.toJSON {
    entries = [{path = "~/.agents/skills";}];
  };

  home.activation.setupGemini = lib.hm.dag.entryAfter ["writeBoundary"] (lib.concatStrings (
    # Same servers for Gemini CLI (settings.json), agy CLI and both Antigravity apps
    # (mcp_config.json); only the remote-server field names differ
    [(ai.own "json" ".gemini/settings.json" "mcpServers" ai.mcp.gemini)]
    ++ map (f: ai.own "json" ".gemini/${f}/mcp_config.json" "mcpServers" ai.mcp.antigravity) [
      "config"
      "antigravity"
      "antigravity-ide"
    ]
    # agy/Antigravity plugins (harness-owned): superpowers is OpenCode-only and
    # humanizer comes from npx skills, so their plugins stay off; keep the rest
    ++ [
      (ai.merge "json" ".gemini/config/config.json" "plugins" {
        superpowers.enabled = false;
        humanizer.enabled = false;
      })
    ]
  ));
}
