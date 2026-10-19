{
  lib,
  pkgs,
  ai,
  ...
}: {
  home.file =
    {
      # Claude has no user-level AGENTS.md, so the shared file is linked as CLAUDE.md
      ".claude/CLAUDE.md".source = ai.agentsMd;
    }
    # Claude does not scan ~/.agents/skills: mirror the portable skills,
    # plus Claude-only skills (./skills) that must not reach other harnesses
    // ai.mkSkills ".claude/skills" ai.skillsRoot ai.portableSkills
    // ai.mkSkills ".claude/skills" ./skills (ai.dirsIn ./skills);

  # ~/.claude.json and ~/.claude/settings.json are Claude-owned: merge keys only.
  home.activation.setupClaude = lib.hm.dag.entryAfter ["writeBoundary"] (lib.concatStrings [
    (ai.merge "json" ".claude.json" "mcpServers" ai.mcp.claude)
    # Superpowers retired: the persona plus built-in plan mode, /code-review and
    # /security-review cover it without a forced skill check on every turn
    (ai.merge "json" ".claude/settings.json" "enabledPlugins" {
      "superpowers@claude-plugins-official" = false;
    })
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
