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
    (ai.own "json" f "mcp" ai.mcp.opencode)
    (ai.merge "json" f "plugin" []) # V1 key: [] replaces the old superpowers entry
    # Superpowers for OpenCode only, through its own plugin (V2 key)
    (ai.merge "json" f "plugins" ["superpowers@git+https://github.com/obra/superpowers.git"])
    # OpenCode always scans ~/.claude/skills: hide Claude-only skills. The array
    # replaces the whole key, so permission rules belong here, not in OpenCode.
    (ai.merge "json" f "permissions" (map (n: {
        action = "skill";
        resource = n;
        effect = "deny";
      })
      ai.skills.hiddenFromOpencode))
    # replace: lmstudio is written whole, so models removed below leave the file
    (ai.replace "json" f "provider" {
      lmstudio = {
        npm = "@ai-sdk/openai-compatible";
        name = "LM Studio (local)";
        options.baseURL = "http://localhost:1234/v1";
        models = lib.genAttrs [
          # Ids as LM Studio's /v1/models lists them
          "qwen4-35b-a3b-mlx"
          "huihui-qwen4-35b-a3b-abliterated"
          "deepseek-v4-flash-0731" # served by `tukituki start deepseek` (~/Development/ollama.cpp), not LM Studio
          "gpt-oss-120b-derestricted-mlx"
          "qwen3.8-27b-obliterated"
          "orcasaq-2-cyber-27b-uncensored"
          "zai-org/glm-4.7-flash"
          "meta/muse-glimmer-1.5"
          "google/gemma-4-31b-qat"
          "qwen/qwen3.8-27b"
        ] (name: {inherit name;});
      };
    })
  ]);
}
