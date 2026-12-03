{
  config,
  pkgs,
  tmuxTintScheme ? "base16-nord",
  ...
}: let
  gawk = "${pkgs.gawk}/bin/gawk";

  # Script to get CPU usage.
  #
  # Approximated from the 1-minute load average, normalised by core count.
  # This is effectively free — two sysctl reads, no process-table walk.
  #
  # The previous implementation shelled out to `top -l 1`, which walks the
  # entire process/thread table and takes ~3.5s PER CALL on this machine.
  # With `status-interval 2` and multiple attached clients, calls piled up
  # (sampler slower than the refresh rate) and pinned several cores in kernel
  # time. Rule: never call `top` from a status bar — it is a full-system
  # profiler, not a metric source. (A single `top -l 1` sample is also not a
  # correct instantaneous CPU%; that needs two samples for a delta.)
  tmux-cpu-script = pkgs.writeShellScriptBin "tmux-cpu" ''
    #!${pkgs.stdenv.shell}
    ncpu=$(/usr/sbin/sysctl -n hw.ncpu)
    /usr/sbin/sysctl -n vm.loadavg | ${gawk} -v n="$ncpu" '{ p = $2 / n * 100; if (p > 100) p = 100; printf "%.0f%%", p }'
  '';

  # Script to get Memory usage, now with absolute paths.
  tmux-mem-script = pkgs.writeShellScriptBin "tmux-mem" ''
    #!${pkgs.stdenv.shell}
    /usr/bin/memory_pressure -Q 2>/dev/null | ${gawk} '/System-wide memory free percentage/ {sub(/%/, "", $5); printf "%d%%", 100 - $5}'
  '';

  # Script to get Battery status, now with absolute paths.
  tmux-batt-script = pkgs.writeShellScriptBin "tmux-batt" ''
    #!${pkgs.stdenv.shell}
    /usr/bin/pmset -g batt | ${gawk} '
      /InternalBattery/ {
        # Extract percentage using regex - matches "100%" pattern
        if (match($0, /([0-9]+)%/, arr)) {
          pct = arr[1]
        } else {
          pct = 0
        }

        # Determine charging state
        if (index($0, "charging") > 0) {
          bolt = " "
        } else {
          bolt = ""
        }

        # Select battery icon based on percentage
        if      (pct >= 80) { icon = "" }
        else if (pct >= 60) { icon = "" }
        else if (pct >= 40) { icon = "" }
        else if (pct >= 20) { icon = "" }
        else                { icon = "" }

        printf "%s%s%d%%", icon, bolt, pct
        exit
      }
    '
  '';

  # Script to get current IP address
  tmux-ip-script = pkgs.writeShellScriptBin "tmux-ip" ''
    #!${pkgs.stdenv.shell}
    ip addr show en0 | grep 'inet ' | awk '{print $2}' | cut -d '/' -f 1
  '';

  # Define the left status bar as a Nix variable for readability.
  statusLeftString = pkgs.lib.strings.concatStrings [
    # --- Apple Logo and Hostname ---
    # We use #h for the short hostname. Use #H for the full one.
    # The icon  is the Apple logo in most Nerd Fonts.
    "#[fg=#${config.colorScheme.palette.base0E},bold] " # Apple Logo
    "#[fg=#${config.colorScheme.palette.base06}]#h " # Hostname
    "#[fg=#${config.colorScheme.palette.base03}]│ " # Separator

    # --- Session Name ---
    # The 󰣇 icon is a nice symbol for tmux itself.
    "#[fg=#${config.colorScheme.palette.base0D},bold]󰣇 " # Session Icon
    "#[fg=#${config.colorScheme.palette.base06}]#S " # Session Name
    "#[fg=#${config.colorScheme.palette.base03}]│ " # Separator

    # --- Window and Pane Counts ---
    "#[fg=#${config.colorScheme.palette.base0A}] " # Window Icon
    "#[fg=#${config.colorScheme.palette.base06}]#{session_windows} " # Window count
    "#[fg=#${config.colorScheme.palette.base03}]• " # Dot Separator
    "#[fg=#${config.colorScheme.palette.base0C}] " # Pane Icon
    "#[fg=#${config.colorScheme.palette.base06}]#{window_panes} " # Pane count
    "#[fg=#${config.colorScheme.palette.base03}]• " # Dot Separator

    # --- Current Working Directory ---
    "#[fg=#${config.colorScheme.palette.base0B}] " # Folder Icon
    "#[fg=#${config.colorScheme.palette.base06}]#{b:pane_current_path} " # Current path (basename only)
    "#[fg=#${config.colorScheme.palette.base03}]│ " # Separator
  ];

  # Combine all parts of the status-right string
  statusRightString = pkgs.lib.strings.concatStrings [
    "#{?client_prefix,#[fg=#${config.colorScheme.palette.base0E}]⌨ #[fg=#${config.colorScheme.palette.base03}]│ ,}"
    "#{?window_zoomed_flag,#[fg=#${config.colorScheme.palette.base0E}] Z #[fg=#${config.colorScheme.palette.base03}]│ ,}"
    "#{?pane_in_mode,#[fg=#${config.colorScheme.palette.base0E}]󰆐 COPY #[fg=#${config.colorScheme.palette.base03}]│ ,}"
    "#{?pane_synchronized,#[fg=#${config.colorScheme.palette.base0E}]󰒡 SYNC #[fg=#${config.colorScheme.palette.base03}]│ ,}"
    "#[fg=#${config.colorScheme.palette.base0A}]󰍛 #[fg=#${config.colorScheme.palette.base06}]#(${tmux-cpu-script}/bin/tmux-cpu) "
    "#[fg=#${config.colorScheme.palette.base03}]│ "
    "#[fg=#${config.colorScheme.palette.base0D}]󰍛 #[fg=#${config.colorScheme.palette.base06}]#(${tmux-mem-script}/bin/tmux-mem) "
    "#[fg=#${config.colorScheme.palette.base03}]│ "
    "#[fg=#${config.colorScheme.palette.base0B}]#(${tmux-batt-script}/bin/tmux-batt) "
    "#[fg=#${config.colorScheme.palette.base03}]│ "
    "#[fg=#${config.colorScheme.palette.base0B}]󰍛 #[fg=#${config.colorScheme.palette.base06}]#(${tmux-ip-script}/bin/tmux-ip) "
    "#[fg=#${config.colorScheme.palette.base03}]│ "
    "#[fg=#${config.colorScheme.palette.base0B}]󰓢 #[fg=#${config.colorScheme.palette.base06}]#{pane_current_command}"
    "#{?#{==:#{pane_current_command},ssh}, #[fg=#${config.colorScheme.palette.base0D}]󰣀 SSH,}  "
  ];

  # Format for the currently active window.
  # Underlines the index for a clean, integrated look.
  windowCurrentFormat = pkgs.lib.strings.concatStrings [
    "#[fg=#${config.colorScheme.palette.base0D},bold,underline] #I "
  ];

  # Format for inactive windows (no change needed).
  windowFormat = pkgs.lib.strings.concatStrings [
    "#[fg=#${config.colorScheme.palette.base04}] #I "
  ];
in {
  programs.tmux = {
    enable = true;
    terminal = "tmux-256color";
    historyLimit = 10000;
    keyMode = "vi";

    extraConfig = ''
      # Prefix key
      unbind C-a
      set -g prefix C-b
      bind C-b send-prefix

      # Better splitting
      bind | split-window -h
      bind - split-window -v

      # Vim-like pane navigation
      bind -r h select-pane -L
      bind -r j select-pane -D
      bind -r k select-pane -U
      bind -r l select-pane -R

      # No-prefix navigation
      bind -n M-h select-pane -L
      bind -n M-j select-pane -D
      bind -n M-k select-pane -U
      bind -n M-l select-pane -R
      bind -n S-Left select-pane -L
      bind -n S-Down select-pane -D
      bind -n S-Up select-pane -U
      bind -n S-Right select-pane -R

      # Enable mouse support
      set -g mouse on

      # Truecolor and key reliability inside tmux
      set -ga terminal-overrides ',xterm-256color:RGB,alacritty:RGB'
      set -sg escape-time 10

      # Modern status bar configuration
      set -g status on
      # Refresh cadence for the status bar. All probes are now near-instant
      # (sysctl / memory_pressure / pmset, each <=0.01s), so this is purely a
      # cosmetic freshness choice, not a performance knob. Kept lively at 5s;
      # tmux's default is 15. Do NOT put anything slow behind this timer.
      set -g status-interval 5
      set -g status-position bottom
      set -g status-justify left
      set -g status-left-length 100
      set -g status-right-length 150
      set -g status-keys vi
      set -g mode-keys vi

      # Status bar styling using nix-colors palette
      set -g status-style "bg=#${config.colorScheme.palette.base00},fg=#${config.colorScheme.palette.base05}"
      set -g message-style "bg=#${config.colorScheme.palette.base02},fg=#${config.colorScheme.palette.base05}"
      set -g message-command-style "bg=#${config.colorScheme.palette.base02},fg=#${config.colorScheme.palette.base05}"
      set -g mode-style "bg=#${config.colorScheme.palette.base0D},fg=#${config.colorScheme.palette.base00}"

      # Pane borders (subtle) to avoid a hard line above status
      set -g pane-border-style "fg=#${config.colorScheme.palette.base01}"
      set -g pane-active-border-style "fg=#${config.colorScheme.palette.base02}"

      # Window list styling and formats
      # set -g window-status-separator "  "
      # set -g window-status-style "bg=default,fg=#${config.colorScheme.palette.base05}"
      # set -g window-status-activity-style "bg=default,fg=#${config.colorScheme.palette.base07}"
      # set -g window-status-format " #[fg=#${config.colorScheme.palette.base04}]#I #[fg=#${config.colorScheme.palette.base06}]#W "
      # set -g window-status-current-style "bg=default,fg=#${config.colorScheme.palette.base0D},bold"
      # set -g window-status-current-format " #[fg=#${config.colorScheme.palette.base0D}] #[fg=#${config.colorScheme.palette.base07},bold]#I #[fg=#${config.colorScheme.palette.base07},bold]#W #[nobold]"

      # --- Window List Styling ---

      # A modest separator to space out the numbers.
      set -g window-status-separator " "

      # Style for windows with activity.
      # Makes the number bold and gives it a notification color.
      set -g window-status-activity-style "fg=#${config.colorScheme.palette.base0A},bold"

      # Base style for all windows (inactive).
      set -g window-status-style "fg=#${config.colorScheme.palette.base05},bg=default"

      # Apply our ultra-minimalist formats.
      set -g window-status-format "${windowFormat}"
      set -g window-status-current-format "${windowCurrentFormat}"

      # Left: session + counts
      set -g status-left "${statusLeftString}"

      # Right: indicators + CPU + MEM + BAT + cmd (+SSH)
      set -g status-right "${statusRightString}"

      # Window notifications
      set -g monitor-activity on
      set -g visual-activity off
    '';

    plugins = with pkgs.tmuxPlugins; [
      {
        plugin = resurrect;
        extraConfig = ''
          # Restore pane contents
          set -g @resurrect-capture-pane-contents 'on'

          # Restore vim/neovim sessions (if using Session.vim)
          set -g @resurrect-strategy-vim 'session'
          set -g @resurrect-strategy-nvim 'session'

          # Restore shell history (optional, can be slow for large histories)
          # set -g @resurrect-save-shell-history 'on'
        '';
      }
    ];
  };
}
