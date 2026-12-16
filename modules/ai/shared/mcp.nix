# Single source of truth for MCP servers, rendered per harness.
#   stdio:  { command; args ? []; env ? {}; }
#   remote: { url; headers ? {}; }
#   only:   harnesses that get it (claude codex gemini grok opencode); omit = all.
#           Antigravity follows gemini.
#   "$VAR" in any string is filled from ~/nix/.env at activation (never in the store).
#   "@HARNESS@" in any string becomes the harness name in capitals (CLAUDE, CODEX,
#           GEMINI, ANTIGRAVITY, GROK, OPENCODE): one credential per harness.
# Keep the default-all set small: every server costs tool-schema context per session.
{
  lib,
  home,
}: let
  # Absolute paths: GUI clients (Antigravity, the Codex app) don't inherit shell PATH
  brew = "/opt/homebrew/bin";

  servers = {
    engram = {
      command = "${brew}/engram";
      args = ["mcp" "--tools=agent"];
      only = ["codex" "gemini" "grok" "opencode"]; # Claude has its own memory
    };
    context7 = {
      command = "${brew}/npx";
      args = ["-y" "@upstash/context7-mcp"];
      env.CONTEXT7_API_KEY = "$CONTEXT7_API_KEY"; # env, not --api-key: keeps it out of `ps`
    };
    chrome-devtools = {
      command = "${brew}/npx";
      args = ["-y" "chrome-devtools-mcp@latest"];
      only = ["opencode"];
    };

    # Situational servers: opt-in per harness
    playwright = {
      command = "${brew}/npx";
      args = ["@playwright/mcp@latest" "--browser" "chromium" "--isolated"];
      env.PLAYWRIGHT_BROWSERS_PATH = "${home}/.cache/ms-playwright";
      only = ["opencode"]; # browser installed by ../claude
    };
    burp = {
      command = "/run/current-system/sw/bin/java";
      args = ["-jar" "${home}/Development/burp/mcp-proxy.jar" "--sse-url" "http://127.0.0.1:9876"];
      only = ["opencode"];
    };
    kali = {
      command = "${home}/Development/MCP-Kali-Server/.venv/bin/python";
      args = ["${home}/Development/MCP-Kali-Server/mcp_server.py" "--server" "$KALI_SERVER_URL"];
      only = ["opencode"];
    };
    # Port 9876 collides with burp's SSE proxy: never run both at once
    blender = {
      command = "${brew}/uvx";
      args = ["blender-mcp"];
      env = {
        BLENDER_HOST = "localhost";
        BLENDER_PORT = "9876";
      };
      only = ["codex" "gemini"];
    };
    paprika = {
      url = "https://mcp.paprika.ai/";
      # One Paprika agent per harness, so the board shows who did what
      headers.Authorization = "Bearer $PAPRIKA_API_KEY_@HARNESS@";
    };
    respondent = {
      url = "http://localhost:22080/mcp";
      headers.Authorization = "Bearer $RESPONDENT_MCP_TOKEN";
      only = ["opencode"];
    };
  };

  clean = lib.filterAttrs (_: v: v != {} && v != []);
  args = s: s.args or [];
  env = s: s.env or {};
  headers = s: s.headers or {};

  render = {
    claude = s:
      clean (
        if s ? url
        then {
          type = "http";
          inherit (s) url;
          headers = headers s;
        }
        else {
          type = "stdio";
          inherit (s) command;
          args = args s;
          env = env s;
        }
      );
    codex = s:
      clean (
        if s ? url
        then {
          inherit (s) url;
          http_headers = headers s;
        }
        else {
          inherit (s) command;
          args = args s;
          env = env s;
        }
      );
    # Gemini CLI (settings.json); remote shape as written by `gemini mcp add --transport http`
    gemini = s:
      clean (
        if s ? url
        then {
          type = "http";
          inherit (s) url;
          headers = headers s;
        }
        else {
          inherit (s) command;
          args = args s;
          env = env s;
        }
      );
    # agy CLI and the Antigravity apps (mcp_config.json): remote servers use serverUrl
    antigravity = s:
      clean (
        if s ? url
        then {
          serverUrl = s.url;
          headers = headers s;
        }
        else {
          inherit (s) command;
          args = args s;
          env = env s;
        }
      );
    # ~/.grok/config.toml [mcp_servers.<name>]
    grok = s:
      clean (
        if s ? url
        then {
          inherit (s) url;
          headers = headers s;
        }
        else {
          inherit (s) command;
          args = args s;
          env = env s;
        }
      );
    opencode = s:
      clean (
        if s ? url
        then {
          type = "remote";
          inherit (s) url;
          headers = headers s;
          enabled = true;
        }
        else {
          type = "local";
          command = [s.command] ++ args s;
          environment = env s;
          enabled = true;
        }
      );
  };

  for = h: lib.filterAttrs (_: s: builtins.elem h (s.only or [h])) servers;

  # "@HARNESS@" -> harness name, in every string of a rendered server
  tag = h: let
    go = v:
      if builtins.isString v
      then builtins.replaceStrings ["@HARNESS@"] [(lib.toUpper h)] v
      else if builtins.isAttrs v
      then lib.mapAttrs (_: go) v
      else if builtins.isList v
      then map go v
      else v;
  in
    go;
in
  # Antigravity shares Gemini's `only` name
  lib.mapAttrs (h: r:
    lib.mapAttrs (_: s: tag h (r s)) (for (
      if h == "antigravity"
      then "gemini"
      else h
    )))
  render
