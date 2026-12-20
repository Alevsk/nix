# ai-merge FMT FILE KEY DESIRED_JSON [merge|own|replace]
#   Set top-level KEY of a harness-owned JSON/TOML file without touching the rest.
#   Object values: entries in DESIRED are deep-merged into existing ones (nested
#   objects merge, arrays/scalars replace), entries this helper wrote last run
#   but no longer wants are pruned (state file), anything else is kept.
#   `own` also prunes entries it never wrote: KEY holds DESIRED's entries only.
#   `replace` is merge, but each entry DESIRED sets replaces the existing one
#   whole instead of deep-merging, so nested keys nix drops are removed too.
#   Non-object values (arrays, scalars) replace KEY outright.
#   "$VAR" in strings is filled from ~/nix/.env through the environment (never
#   argv, sed or the nix store); an unresolved $VAR aborts without writing, so
#   working secrets are never replaced by placeholders. Output is written 0600.
#   Honors home-manager DRY_RUN. Exits non-zero on failure; callers add `|| echo warning`.
fmt=$1 file=$2 key=$3 desired=$4 mode=${5:-merge}
state="${XDG_STATE_HOME:-$HOME/.local/state}/ai-merge/$(printf %s "$file#$key" | tr '/#' '__').json"
envf="${AI_ENV_FILE:-$HOME/nix/.env}"

# [export ]KEY=value lines -> exported env. No eval; comments and malformed
# lines skipped; one pair of surrounding "" or '' quotes is stripped.
if [ -f "$envf" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line#export }
    k=${line%%=*}
    if [[ $line == *=* && $k =~ ^[A-Z_][A-Z0-9_]*$ ]]; then
      v=${line#*=}
      if [[ $v =~ ^\"(.*)\"$ || $v =~ ^\'(.*)\'$ ]]; then v=${BASH_REMATCH[1]}; fi
      export "$k=$v"
    fi
  done <"$envf"
fi

want=$(jq 'walk(if type == "string"
  then gsub("\\$(?<v>[A-Z_][A-Z0-9_]*)"; $ENV[.v] // "$\(.v)") else . end)' "$desired")
missing=$(jq -r '[.. | strings | scan("\\$([A-Z_][A-Z0-9_]*)") | .[0]] | unique | join(" ")' <<<"$want")
if [ -n "$missing" ]; then
  echo "ai-merge: ~${file#"$HOME"} .$key: unresolved $missing (not in $envf), left unchanged" >&2
  exit 1
fi
prev=$(cat "$state" 2>/dev/null || echo '[]')
names=$(jq -c 'if type == "object" then keys else [] end' <<<"$want")

if [[ -v DRY_RUN ]]; then
  echo "ai-merge (dry-run): ~${file#"$HOME"} .$key <- $names"
  exit 0
fi

mkdir -p "$(dirname "$file")" "$(dirname "$state")"
tmp=$(mktemp "$file.XXXXXX")
trap 'rm -f "$tmp"' EXIT
chmod 600 "$tmp"

case $fmt in
json)
  [ -s "$file" ] || echo '{}' >"$file"
  WANT=$want PREV=$prev jq --arg k "$key" --arg mode "$mode" '
    ($ENV.WANT | fromjson) as $w | ($ENV.PREV | fromjson) as $p
    | if ($w | type) == "object"
      then .[$k] = ((.[$k] // {}) | with_entries(select(.key as $n
        | ($w | has($n)) or ($mode != "own" and ($p | index($n)) == null)))
        | if $mode == "replace" then . + $w else . * $w end)
      else .[$k] = $w end
  ' "$file" >"$tmp"
  ;;
toml)
  WANT=$want PREV=$prev python3 - "$file" "$key" "$mode" >"$tmp" <<'PY'
import json, os, sys
from collections.abc import MutableMapping
import tomlkit


def deep(tbl, new):
    for n, v in new.items():
        if mode != "replace" and isinstance(v, dict) and isinstance(tbl.get(n), MutableMapping):
            deep(tbl[n], v)
        else:
            tbl[n] = v


path, key, mode = sys.argv[1], sys.argv[2], sys.argv[3]
doc = tomlkit.parse(open(path).read()) if os.path.exists(path) else tomlkit.document()
want, prev = json.loads(os.environ["WANT"]), json.loads(os.environ["PREV"])
if isinstance(want, dict):
    if key not in doc:
        # [key.<name>] headers only, unless KEY also holds plain values
        doc[key] = tomlkit.table(is_super_table=all(isinstance(v, dict) for v in want.values()))
    tbl = doc[key]
    for n in list(tbl) if mode == "own" else prev:
        if n not in want:
            tbl.pop(n, None)
    deep(tbl, want)
else:
    doc[key] = want
sys.stdout.write(tomlkit.dumps(doc))
PY
  ;;
*)
  echo "ai-merge: unknown format $fmt" >&2
  exit 1
  ;;
esac

mv "$tmp" "$file"
trap - EXIT
printf '%s\n' "$names" >"$state"
echo "ai-merge: ~${file#"$HOME"} .$key <- $names"
