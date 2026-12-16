{
  lib,
  pkgs,
  ai,
  ...
}: {
  # Claude has no user-level AGENTS.md, so the shared file is linked as CLAUDE.md.
  # Skills (~/.claude/skills) come from ../shared/skills.nix.
  home.file.".claude/CLAUDE.md".source = ai.agentsMd;

  # ~/.claude.json and ~/.claude/settings.json are Claude-owned: merge keys only.
  home.activation.setupClaude = lib.hm.dag.entryAfter ["writeBoundary"] (lib.concatStrings [
    (ai.own "json" ".claude.json" "mcpServers" ai.mcp.claude)
    # Superpowers is OpenCode-only and humanizer comes from npx skills: their
    # plugins stay off so nothing loads twice or with a bootstrap hook
    (ai.merge "json" ".claude/settings.json" "enabledPlugins" {
      "superpowers@claude-plugins-official" = false;
      "humanizer@humanizer" = false;
    })
    # claude.ai account connectors are unused here; keep their tools and instructions out
    (ai.merge "json" ".claude/settings.json" "env" {
      ENABLE_CLAUDEAI_MCP_SERVERS = "false";
    })
    # MCP is nix-only: drop project-scoped servers (`claude mcp add` default scope)
    ''
      if [[ ! -v DRY_RUN && -f "$HOME/.claude.json" ]]; then
        cj="$HOME/.claude.json" tmp=$(mktemp "$HOME/.claude.json.XXXXXX")
        chmod 600 "$tmp"
        if ${pkgs.jq}/bin/jq 'if .projects then .projects |= map_values(if .mcpServers then .mcpServers = {} else . end) else . end' "$cj" >"$tmp"; then
          mv "$tmp" "$cj"
        else
          rm -f "$tmp"
          echo "warning: failed to clear project MCP servers in ~/.claude.json" >&2
        fi
      fi
    ''
  ]);

  # chrome-for-testing for the Playwright MCP --isolated mode. A marker file
  # avoids re-running npx on every switch; delete it to force a reinstall.
  home.activation.installPlaywrightBrowser = lib.hm.dag.entryAfter ["writeBoundary"] ''
    pwBrowsers="$HOME/.cache/ms-playwright"
    pwMarker="$pwBrowsers/.chrome-for-testing-installed"
    if [ -f "$pwMarker" ]; then
      :
    elif [[ -v DRY_RUN ]]; then
      echo "would install chrome-for-testing for Playwright MCP"
    elif PLAYWRIGHT_BROWSERS_PATH="$pwBrowsers" ${pkgs.nodejs}/bin/npx -y @playwright/mcp install-browser chrome-for-testing; then
      touch "$pwMarker"
    else
      echo "warning: failed to install chrome-for-testing for Playwright MCP" >&2
    fi
  '';
}
