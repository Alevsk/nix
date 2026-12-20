{
  lib,
  ai,
  ...
}: let
  f = ".config/opencode/opencode.json";

  # LM Studio models (ids as its /v1/models lists them) -> context window
  # opencode compacts at. Keep it at or below what the model is loaded with
  # (LM Studio loads at the model's max), or opencode overflows instead of
  # compacting. Models whose max is 1M are capped at 256K to keep prompts fast.
  lmstudioModels = {
    "qwen4-35b-a3b-mlx" = 262144;
    "huihui-qwen4-35b-a3b-abliterated" = 262144;
    "qwen/qwen3.8-27b" = 262144;
    "orcasaq-2-cyber-27b-uncensored" = 262144;
    "meta/muse-glimmer-1.5" = 262144;
    "zai-org/glm-4.7-flash" = 202752;
    # Also served by `tukituki start ollama`: link_lmstudio.py gives Ollama's
    # copy the same num_ctx (max, capped at 256K), so one limit fits both
    "google/gemma-4-31b-qat" = 262144;
    "qwen3.8-27b-obliterated" = 262144;
    "gpt-oss-120b-derestricted-mlx" = 131072;
    # Served by `tukituki start deepseek` (~/Development/ollama.cpp), not LM
    # Studio; must equal DEEPSEEK_CTX in its .env
    "deepseek-v4-flash-0731" = 131072;
  };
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
    # replace: lmstudio is written whole, so models removed from lmstudioModels leave the file
    (ai.replace "json" f "provider" {
      lmstudio = {
        npm = "@ai-sdk/openai-compatible";
        name = "LM Studio (local)";
        options.baseURL = "http://localhost:1234/v1";
        models =
          lib.mapAttrs (name: context: {
            inherit name;
            limit = {
              inherit context;
              output = 32768; # room for reasoning models to think
            };
          })
          lmstudioModels;
      };
    })
  ]);
}
