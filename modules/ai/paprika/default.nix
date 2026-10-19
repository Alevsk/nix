{
  pkgs,
  lib,
  ...
}: {
  # Paprika CLI (kanban for humans and agents): ~/.local/bin/paprika.
  # MCP access is configured in ../shared/mcp.nix; the CLI adds `paprika watch`
  # and project creation, which the MCP tools don't cover.
  home.sessionPath = ["$HOME/.local/bin"];

  home.activation.installPaprika = lib.hm.dag.entryAfter ["writeBoundary"] ''
    export PATH="${lib.makeBinPath (with pkgs; [curl coreutils python3])}:$PATH"
    $DRY_RUN_CMD ${./setup/install-paprika.sh}
  '';
}
