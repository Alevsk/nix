{
  config,
  pkgs,
  lib,
  nix-colors,
  ...
}: let
  # CHANGE THIS LINE TO SWITCH THEMES
  # Available: nord, dracula, tokyonight, ocean, catppuccin,
  #            gruvbox, gruvbox-light, solarized-dark, solarized-light,
  #            onedark, monokai, rose-pine, rose-pine-moon, everforest, kanagawa
  currentThemeName = "nord";

  # CHANGE THIS LINE TO SWITCH PROMPT STYLE
  # Available: lean, classic, rainbow, pure, powerline, developer,
  #            unix, minimal, boxed, capsule, slanted, starship, hacker, arrow, soft
  promptStyle = "unix";

  # CHANGE THIS LINE TO SWITCH PROMPT ENGINE
  # Available: powerlevel10k, starship
  promptEngine = "powerlevel10k";

  # CHANGE THIS LINE TO AUTO START TMUX WHEN OPENING A NEW TERMINAL
  autoStartTmux = false;

  # CHANGE THIS LINE TO SWITCH DOCKER RUNTIME
  dockerRuntime = "colima"; # Available: "colima", "docker-desktop", "orbstack"

  # Theme mapping for nix-colors schemes
  themeMap = {
    # Original themes
    "nord" = nix-colors.colorSchemes.nord;
    "dracula" = nix-colors.colorSchemes.dracula;
    "tokyonight" = nix-colors.colorSchemes.tokyo-night-dark;
    "ocean" = nix-colors.colorSchemes.ocean;
    "catppuccin" = nix-colors.colorSchemes.catppuccin-mocha;
    # Gruvbox - warm retro, extremely popular
    "gruvbox" = nix-colors.colorSchemes.gruvbox-dark-medium;
    "gruvbox-light" = nix-colors.colorSchemes.gruvbox-light-medium;
    # Solarized - classic scientific palette
    "solarized-dark" = nix-colors.colorSchemes.solarized-dark;
    "solarized-light" = nix-colors.colorSchemes.solarized-light;
    # One Dark - Atom's popular theme
    "onedark" = nix-colors.colorSchemes.onedark;
    # Monokai - Sublime Text classic
    "monokai" = nix-colors.colorSchemes.monokai;
    # Rosé Pine - modern aesthetic
    "rose-pine" = nix-colors.colorSchemes.rose-pine;
    "rose-pine-moon" = nix-colors.colorSchemes.rose-pine-moon;
    # Everforest - soft green tones
    "everforest" = nix-colors.colorSchemes.everforest;
    # Kanagawa - Japanese inspired
    "kanagawa" = nix-colors.colorSchemes.kanagawa;
  };

  # Get the selected theme
  selectedTheme = themeMap.${currentThemeName};

  # Map current theme to tinted-tmux base16 scheme
  tintedTmuxSchemeMap = {
    "nord" = "base16-nord";
    "dracula" = "base16-dracula";
    "tokyonight" = "base16-tokyo-night-dark";
    "ocean" = "base16-ocean";
    "catppuccin" = "base16-catppuccin-mocha";
    "gruvbox" = "base16-gruvbox-dark-medium";
    "gruvbox-light" = "base16-gruvbox-light-medium";
    "solarized-dark" = "base16-solarized-dark";
    "solarized-light" = "base16-solarized-light";
    "onedark" = "base16-onedark";
    "monokai" = "base16-monokai";
    "rose-pine" = "base16-rose-pine";
    "rose-pine-moon" = "base16-rose-pine-moon";
    "everforest" = "base16-everforest";
    "kanagawa" = "base16-kanagawa";
  };
  tmuxTintScheme = tintedTmuxSchemeMap.${currentThemeName};
in {
  # Make theme and prompt style available to modules
  _module.args = {
    terminalTheme = selectedTheme;
    promptStyle = promptStyle;
    promptEngine = promptEngine;
    tmuxTintScheme = tmuxTintScheme;
    # Expose theme name so modules can map to plugins
    currentThemeName = currentThemeName;
    autoStartTmux = autoStartTmux;
    dockerRuntime = dockerRuntime;
  };
  imports = [
    ./modules/ai
    ./modules/cli/fzf.nix
    ./modules/cli/gcloud.nix
    ./modules/cli/lf
    ./modules/desktop/wallpaper.nix
    ./modules/development/colima.nix
    ./modules/development/docker.nix
    ./modules/development/golang.nix
    ./modules/development/nodejs.nix
    ./modules/development/protobuf.nix
    ./modules/development/python.nix
    ./modules/editor/neovim.nix
    ./modules/git/git.nix
    ./modules/multiplexer/herdr-core.nix
    ./modules/multiplexer/tmux.nix
    ./modules/shell/zsh.nix
    ./modules/shell/starship.nix
    ./modules/terminal/alacritty.nix
  ];

  # Set nix-colors colorScheme (used by nix-colors modules)
  colorScheme = selectedTheme;

  # Enable Stylix with nix-colors integration
  stylix = {
    enable = true;
    base16Scheme = selectedTheme;

    # Configure fonts
    fonts = {
      monospace = {
        package = pkgs.nerd-fonts.meslo-lg;
        name = "MesloLGS Nerd Font";
      };
      sansSerif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Sans";
      };
      serif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Serif";
      };
    };

    # Cursor theming is Linux-only: stylix maps stylix.cursor to
    # home.pointerCursor behind an isLinux guard, but its x11/gtk targets
    # still leak partial home.pointerCursor definitions on darwin, which
    # breaks evaluation with home-manager >= Sep 2026. Keep this null on
    # macOS; restore package/name/size only on Linux hosts.
    # cursor = {
    #   package = pkgs.bibata-cursors;
    #   name = "Bibata-Modern-Classic";
    #   size = 24;
    # };
    cursor = null;
  };

  # Home Manager needs a bit of information about you and the paths it should manage.
  home.username = "alevsk";
  home.homeDirectory = "/Users/alevsk";

  # Add custom development binaries to PATH
  home.sessionPath = [
    "${config.home.homeDirectory}/Development/rbac-scope/bin"
    # Homebrew is normally added via ~/.zprofile (login shells only); add it
    # here so non-interactive SSH sessions (e.g. herdr mobile) find brew binaries.
    "/opt/homebrew/bin"
    "/opt/homebrew/sbin"
  ];

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  home.stateVersion = "24.05";

  # Allow unfree packages in Home Manager
  nixpkgs.config.allowUnfree = true;

  # Packages that should be installed to the user profile.
  # This is the recommended place for user-facing software
  # e.g. CLI tools, developer utilities, GUI apps (if packaged in Nix), etc.
  home.packages = with pkgs; [
    bat
    ffuf
    grpcurl
    ncurses
    tmux-mem-cpu-load
  ];

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
