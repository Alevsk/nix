{
  pkgs,
  lib,
  ...
}: {
  # herdr-core (hc): the host side the Herdr mobile app connects to over SSH.
  # Not in nixpkgs or brew (brew's `herdr` is the TUI, `herdr-app` the desktop
  # app). The official installer installs to ~/.local/bin, or updates in place.
  home.sessionPath = ["$HOME/.local/bin"];

  # Subshell: activation snippets share one shell, and /usr/bin ahead of HM's
  # PATH would make later steps (linkGeneration's `find -printf`) use BSD tools
  home.activation.installHerdrCore = lib.hm.dag.entryAfter ["writeBoundary"] ''
    (
      export PATH="${lib.makeBinPath (with pkgs; [curl coreutils gnutar gnused])}:/usr/bin:/bin:$PATH"
      $DRY_RUN_CMD sh -c 'curl -fsSL https://releases.herdr.dev/core/install.sh | sh' \
        || echo "Warning: herdr-core install failed" >&2
    )
  '';
}
