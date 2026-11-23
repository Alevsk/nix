# Agent Skills nix deploys itself: ones with no upstream installer.
# Third-party skills use their own installer (`npx skills add <repo> -g -a claude-code`);
# its lock file is linked to ./skills/npx-skills.lock.json, the inventory of those.
#   src:    skill directory; omit = ./skills/<name>
#   link:   absolute path linked live (out of the store): your own skill repos,
#           edits apply without a switch
#   only:   harnesses that get it (claude codex gemini grok opencode); omit = all.
#           Antigravity follows gemini, as in mcp.nix.
#   enable: false keeps it declared but deployed nowhere.
# All-harness skills land in ~/.agents/skills (read natively by Codex, Gemini CLI,
# OpenCode and Grok; Antigravity via ../gemini's skills.json) plus ~/.claude/skills;
# `only` skills in each listed harness's dirs.
# npx skills and claude.ai synced/ share the same dirs.
# Every skill's description costs context in every session: keep the set lean.
{
  lib,
  home,
  link,
}: let
  skills =
    {
      paprika = {};
      ugly-ad-video = {};
      codex.only = ["claude"]; # drives the Codex CLI from inside Claude
    }
    // lib.mapAttrs (_: path: {link = "${home}/Development/${path}";}) {
      social-launch = "social-launch";
      operation-film = "cyber-operations/.agents/skills/operation-film";
      tech-explainer = "security-animations/.agents/skills/tech-explainer";
    };

  # Native skills dirs per harness, for `only` skills
  dirs = {
    claude = [".claude/skills"];
    codex = [".codex/skills"]; # deprecated $CODEX_HOME/skills, still scanned
    gemini = [".gemini/skills" ".gemini/config/skills"]; # Gemini CLI; agy and Antigravity
    grok = [".grok/skills"];
    opencode = [".config/opencode/skills"];
  };

  on = lib.filterAttrs (_: s: s.enable or true) skills;
  src = n: s: s.src or (./skills + "/${n}");
  # Claude does not scan ~/.agents/skills
  targets = s:
    if s ? only
    then lib.concatMap (h: dirs.${h}) s.only
    else [".agents/skills"] ++ dirs.claude;
in {
  # One home.file entry per skill (store copies recursive, so tool-installed
  # skills can share the dirs; `link` skills one symlink to the repo)
  files = lib.concatMapAttrs (n: s:
    lib.listToAttrs (map (d:
      lib.nameValuePair "${d}/${n}" (
        if s ? link
        then {source = link s.link;}
        else {
          source = src n s;
          recursive = true;
        }
      ))
    (targets s)))
  on;

  # OpenCode also scans ~/.claude/skills: Claude skills it must not load
  hiddenFromOpencode = builtins.attrNames (lib.filterAttrs (_: s:
    builtins.elem "claude" (s.only or [])
    && !builtins.elem "opencode" s.only)
  on);
}
