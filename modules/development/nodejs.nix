{
  pkgs,
  lib,
  ...
}: {
  home.packages = with pkgs; [
    nodejs
    yarn
    pnpm
    bun
    typescript
    prettier
    eslint_d
  ];

  home.sessionVariables = {
    # Set npm global directory to avoid permission issues
    NPM_CONFIG_PREFIX = "$HOME/.npm-global";
  };

  # Add npm and bun global bin to PATH
  home.sessionPath = [
    "$HOME/.npm-global/bin"
    "$HOME/.bun/bin"
  ];

  # Auto-install global tools not available in nixpkgs
  home.activation.installNodePackages = lib.hm.dag.entryAfter ["writeBoundary"] ''
    (
      export PATH="$HOME/.bun/bin:${lib.makeBinPath (with pkgs; [nodejs bun gawk gnugrep])}:$PATH"
      $DRY_RUN_CMD ${./setup/install-npm-tools.sh}
    )
  '';
}
