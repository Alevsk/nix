{
  config,
  pkgs,
  ...
}: {
  programs.fzf = {
    enable = true;
    defaultOptions = [
      ("--color="
        + (
          "fg:#${config.colorScheme.palette.base05},bg:#${config.colorScheme.palette.base00},"
          + "hl:#${config.colorScheme.palette.base0D},"
          + "fg+:#${config.colorScheme.palette.base06},bg+:#${config.colorScheme.palette.base01},"
          + "hl+:#${config.colorScheme.palette.base0E},"
          + "border:#${config.colorScheme.palette.base03},header:#${config.colorScheme.palette.base0E},"
          + "gutter:#${config.colorScheme.palette.base00},prompt:#${config.colorScheme.palette.base0D},"
          + "pointer:#${config.colorScheme.palette.base08},marker:#${config.colorScheme.palette.base0B},"
          + "spinner:#${config.colorScheme.palette.base0C},info:#${config.colorScheme.palette.base0A}"
        ))
      "--height=60%"
      "--layout=reverse"
      "--border=rounded"
      "--margin=1,2"
      "--padding=1"
      "--preview-window=right:50%:wrap"
      "--bind=ctrl-u:preview-page-up,ctrl-d:preview-page-down"
      "--bind=ctrl-f:page-down,ctrl-b:page-up"
      "--prompt='❯ '"
      "--pointer='▶'"
      "--marker='✓'"
      "--header='Press CTRL-F/B for page navigation, CTRL-U/D for preview scroll'"
    ];
  };
}
