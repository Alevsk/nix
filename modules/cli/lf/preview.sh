# lf previewer hot path: runs on every cursor move.
# Args: file width height x y mode(preview|preload)
# Wrapper sets PATH and BAT_THEME. This is bash (pkgs.writeShellScript).

file=$1
width=${2:-80}
height=${3:-24}
mode=${6:-preview}

[[ -n $file && -e $file ]] || exit 0

CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/lf"
[[ -d $CACHE ]] || mkdir -p "$CACHE"

# Cheap: skip ffmpeg/pdf/chafa during preload so scrolling stays snappy.
# Real preview fills the cache; the next hover is a hit.
expensive_ok=1
[[ $mode == preload ]] && expensive_ok=0

stat_id() {
  stat -c '%s.%Y' "$file" 2>/dev/null || stat -f '%z.%m' "$file"
}

cache_file() {
  local sum
  sum=$(printf '%s' "$file.$(stat_id).$1.${width}x${height}" | cksum)
  printf '%s/%s' "$CACHE" "${sum%% *}"
}

chafa_draw() {
  chafa --format symbols --animate off --polite on --work 1 \
    --size "${width}x${height}" "$1" 2>/dev/null
}

bat_preview() {
  bat --color=always --style=plain --paging=never \
    --theme="${BAT_THEME:-ansi}" \
    --terminal-width="$width" \
    --line-range=":${height}" \
    "$@" 2>/dev/null
}

# Directories: one eza process. Never --git (walks the index on every hover).
if [[ -d $file ]]; then
  eza -lah --icons --group-directories-first --color=always --no-quotes -- "$file" 2>/dev/null \
    | head -n "$height"
  # Only cheap branch name, and only at a worktree root (.git file or dir).
  if [[ -e $file/.git ]]; then
    printf '\n  '
    git -C "$file" branch --show-current 2>/dev/null
  fi
  exit 0
fi

base=${file##*/}
ext=${base##*.}
ext=${ext,,}
[[ $base == *.* ]] || ext=

# Extension first — avoid file(1) magic on the common path.
case $ext in
  jpg|jpeg|png|gif|webp|avif|bmp|tif|tiff|ico|heic|jxl|svg)
    ((expensive_ok)) || exit 0
    chafa_draw "$file"
    exit 0
    ;;
  mp4|mkv|mov|webm|avi|m4v|m4p)
    ((expensive_ok)) || exit 0
    thumb=$(cache_file vid)
    if [[ ! -f $thumb ]]; then
      ffmpeg -nostdin -hide_banner -loglevel error -an -sn \
        -ss 00:00:01 -i "$file" -frames:v 1 -f mjpeg -y "$thumb" 2>/dev/null \
        || { rm -f "$thumb"; exit 0; }
    fi
    [[ -s $thumb ]] && chafa_draw "$thumb"
    exit 0
    ;;
  mp3|wav|flac|aac|ogg|m4a|opus|wma)
    # ffprobe is one process; don't fall back to a second ffmpeg.
    ffmpeg -nostdin -hide_banner -i "$file" 2>&1 | head -n "$height"
    exit 0
    ;;
  pdf)
    ((expensive_ok)) || exit 0
    thumb=$(cache_file pdf)
    if [[ ! -f $thumb.png ]]; then
      pdftoppm -f 1 -l 1 -png -singlefile -r 48 "$file" "$thumb" 2>/dev/null || true
    fi
    if [[ -f $thumb.png ]]; then
      chafa_draw "$thumb.png"
      printf '\n'
    fi
    pdftotext -l 2 -nopgbrk -q "$file" - 2>/dev/null | head -n 6
    exit 0
    ;;
  json|jsonc|json5)
    # jq parses the whole file; bat only reads the first pane of lines.
    bat_preview -l json "$file"
    exit 0
    ;;
  7z|zip|rar|jar|apk)
    7z l -- "$file" 2>/dev/null | head -n "$height" && exit 0
    unzip -l -- "$file" 2>/dev/null | head -n "$height"
    exit 0
    ;;
  tar|tgz|tbz|tbz2|txz)
    tar tf "$file" 2>/dev/null | head -n "$height"
    exit 0
    ;;
  gz|bz2|xz|zst)
    tar tf "$file" 2>/dev/null | head -n "$height" && exit 0
    file --brief -- "$file"
    exit 0
    ;;
  md|markdown|mdx|mkd)
    mdcat --local --columns "$width" "$file" 2>/dev/null | head -n "$height" && exit 0
    bat_preview -l markdown "$file"
    exit 0
    ;;
  yml|yaml)
    bat_preview -l yaml "$file"
    exit 0
    ;;
  toml)
    bat_preview -l toml "$file"
    exit 0
    ;;
  nix)
    bat_preview -l nix "$file"
    exit 0
    ;;
  sh|bash|zsh)
    bat_preview -l bash "$file"
    exit 0
    ;;
esac

# Unknown extension: one file(1) call, then dispatch.
mime=$(file --mime-type --brief -- "$file" 2>/dev/null) || mime=application/octet-stream

case $mime in
  image/*)
    ((expensive_ok)) || exit 0
    chafa_draw "$file"
    exit 0
    ;;
  video/*)
    ((expensive_ok)) || exit 0
    thumb=$(cache_file vid)
    if [[ ! -f $thumb ]]; then
      ffmpeg -nostdin -hide_banner -loglevel error -an -sn \
        -ss 00:00:01 -i "$file" -frames:v 1 -f mjpeg -y "$thumb" 2>/dev/null \
        || { rm -f "$thumb"; exit 0; }
    fi
    [[ -s $thumb ]] && chafa_draw "$thumb"
    exit 0
    ;;
  audio/*)
    ffmpeg -nostdin -hide_banner -i "$file" 2>&1 | head -n "$height"
    exit 0
    ;;
  application/pdf)
    ((expensive_ok)) || exit 0
    pdftotext -l 8 -nopgbrk -q "$file" - 2>/dev/null | head -n "$height"
    exit 0
    ;;
  text/*|application/json|application/javascript|application/xml|application/toml|application/x-sh|application/x-shellscript|application/x-empty|inode/x-empty)
    bat_preview "$file"
    exit 0
    ;;
esac

# Binary: one file(1) line + a 256-byte hexdump. No second file(1).
file --brief -- "$file" 2>/dev/null
printf '\n'
od -A x -t x1z -N 256 -- "$file" 2>/dev/null | head -n 16
exit 0
