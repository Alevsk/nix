{config, ...}: {
  # nix-darwin Homebrew configuration
  # Policy: Use Homebrew for GUI apps/macOS bundles and select CLI tooling
  # that is better supported via brew; keep lists alphabetized to ease review.
  homebrew = {
    enable = true;

    brews = [
      "alevsk/tap/natop"
      "ansible"
      "ast-grep"
      "awscli"
      "azure-cli"
      "cliclick"
      "cloud-provider-kind"
      "cocoapods"
      "composiohq/tap/composio"
      "dive"
      "doctl"
      "duckdb"
      "dvaldivia/tap/tukituki"
      "elevenlabs/tap/elevenlabs"
      "ffmpeg-full"
      "ffmpeg"
      "gemini-cli" # better support and maintenance in brew than nix store
      "gentleman-programming/tap/engram"
      "gh"
      "git-lfs"
      "gitleaks"
      "gogcli"
      "golang-migrate"
      "gopeed"
      "gradle"
      "graphviz"
      "helm"
      "herdr"
      "higgsfield-ai/tap/higgsfield"
      "hugo"
      "hunk"
      "imagemagick"
      "iproute2mac"
      "k9s"
      "kimi-code"
      "kind"
      "kubectl"
      "kubectx"
      "kubectx"
      "kubeshark"
      "kustomize"
      "labctl"
      "lazygit"
      "libpq"
      "mactop"
      "mas"
      "minio-mc"
      "mise" # project toolchains (mise.toml), e.g. noiva's
      "node"
      "nvm"
      "oci-cli"
      "ollama" # better support via brew on macOS
      "opencode"
      "openjdk@17"
      "opentofu"
      "openvpn"
      "p7zip"
      "pi-coding-agent"
      "playwright-cli"
      "prowler"
      "python@3.13"
      "qpdf"
      "resend/cli/resend"
      "ripgrep"
      "rjyo/moshi/moshi-hook"
      "rtk"
      "rustup"
      "scoutsuite"
      "sshpass"
      "stripe-cli"
      "swiftlint"
      "trufflehog"
      "util-linux"
      "uv"
      "watch"
      "xcodegen"
      "yarn"
      "yt-dlp"
      "zoxide"
    ];

    casks = [
      "1password-cli"
      "1password"
      "alacritty"
      "android-commandlinetools"
      "another-redis-desktop-manager"
      "antigravity-cli"
      "antigravity-ide"
      "antigravity"
      "balenaetcher"
      "bambu-studio"
      "beekeeper-studio"
      "blender"
      "burp-suite"
      "caido"
      "claude-code@latest"
      "codex"
      "comfy"
      "cursor-cli"
      "discord"
      "docker-desktop"
      "dropbox"
      "firefox"
      "flutter"
      "font-noto-emoji"
      "font-noto-sans-cjk"
      "godot"
      "google-chrome"
      "google-drive"
      "grok-bot"
      "grok-build"
      "hammerspoon"
      "iina"
      "inkscape"
      "iterm2"
      "karabiner-elements"
      "little-snitch"
      "lm-studio"
      "macdown"
      "mullvad-vpn"
      "muse-code"
      "neo4j-desktop"
      "ngrok"
      "obs"
      "obsidian"
      "orbstack"
      "qflipper"
      "raspberry-pi-imager"
      "rectangle"
      "slack"
      "spotify"
      "steam"
      "sublime-text"
      "telegram"
      "the-unarchiver"
      "typewhisper/tap/typewhisper"
      "utm"
      "visual-studio-code"
      "wireshark-app"
      "zcode"
      "zoom"
    ];

    # Temporarily "none" — Homebrew 5.1.15 requires --force/--force-cleanup/$HOMEBREW_ASK
    # for `brew bundle install --cleanup`, but nix-darwin's activation script doesn't pass
    # them yet. Re-enable once nix-darwin PR #1774 merges:
    # https://github.com/nix-darwin/nix-darwin/pull/1774
    onActivation.cleanup = "none";
    onActivation.autoUpdate = true;
    # upgrade=false: do NOT `brew upgrade` every cask/brew on each rebuild.
    # Rationale: nix-homebrew runs brew as the non-root user, so upgrading any
    # cask whose app is root-owned or App-Management-protected forces a per-cask
    # `sudo`, and sudo's 5-min credential cache expires during the long downloads
    # between casks -> the rebuild prompts for the password repeatedly. The GUI
    # apps here self-update anyway. Activation now only INSTALLS missing casks.
    # To upgrade intentionally, run `brew upgrade` manually (optionally with a
    # `sudo -v` keepalive loop so one password covers the whole run).
    onActivation.upgrade = false;
  };
}
