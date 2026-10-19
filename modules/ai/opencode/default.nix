{
  lib,
  ai,
  ...
}: let
  f = ".config/opencode/opencode.json";
in {
  # Native global AGENTS.md (previously fell back to ~/.claude/CLAUDE.md)
  xdg.configFile."opencode/AGENTS.md".source = ai.agentsMd;

  # opencode.json is OpenCode-owned: merge keys only
  # Before setupLaunchAgents, which can `exit` the activation on a launchd error
  home.activation.setupOpencode = lib.hm.dag.entryBetween ["setupLaunchAgents"] ["writeBoundary"] (lib.concatStrings [
    (ai.merge "json" f "mcp" ai.mcp.opencode)
    (ai.merge "json" f "plugin" []) # [] replaces the old superpowers entry
    (ai.merge "json" f "provider" {
      lmstudio = {
        npm = "@ai-sdk/openai-compatible";
        name = "LM Studio (local)";
        options.baseURL = "http://localhost:1234/v1";
        models = lib.genAttrs [
          "orcasaq-2-cyber-27b-uncensored"
          "kimi-dev-72b"
          "zai-org/glm-4.7-flash"
          "meta/muse-glimmer"
          "google/gemma-4-31b-qat"
          "qwen/qwen3.8-27b"
          "qwen/qwen3.6-35b-a3b"
          "qwen/qwen3-vl-30b"
          "txgsync/gpt-oss-120b-Derestricted-mxfp4-mlx"
        ] (name: {inherit name;});
      };
    })
  ]);
}
