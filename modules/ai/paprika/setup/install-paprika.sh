#!/usr/bin/env bash
# Install or update the Paprika CLI (https://docs.paprika.ai/cli/) in ~/.local/bin.
# Not in nixpkgs or brew. Install logic follows the official
# https://docs.paprika.ai/cli/install.sh (download + sha256 check); updates use
# the CLI's own `paprika update`.
set -euo pipefail

API="${PAPRIKA_API:-https://app.paprika.ai}"
BIN_DIR="${HOME}/.local/bin"
BIN="${BIN_DIR}/paprika"

if [ -x "$BIN" ]; then
  if "$BIN" update --json >/dev/null 2>&1; then
    echo "paprika $("$BIN" version 2>/dev/null) up to date"
  else
    echo "Warning: paprika update failed" >&2
  fi
  exit 0
fi

os=$(uname -s | tr '[:upper:]' '[:lower:]')
case "$(uname -m)" in
  x86_64 | amd64) arch=amd64 ;;
  aarch64 | arm64) arch=arm64 ;;
  *)
    echo "Unsupported architecture: $(uname -m)" >&2
    exit 0
    ;;
esac

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

echo "Installing paprika ${os}/${arch}..."
if ! curl -fsSL "$API/v1/cli/download/latest/${os}/${arch}" -o "$tmp"; then
  echo "Warning: failed to download paprika" >&2
  exit 0
fi

want=$(curl -fsSL "$API/v1/cli/latest" | python3 -c '
import json, sys
for a in json.load(sys.stdin).get("artifacts") or []:
    if a.get("os") == sys.argv[1] and a.get("arch") == sys.argv[2]:
        print(a.get("sha256") or "")
        break
' "$os" "$arch" || true)
got=$(sha256sum "$tmp" | cut -d' ' -f1)
if [ -z "$want" ] || [ "$got" != "$want" ]; then
  echo "Warning: paprika sha256 mismatch or unavailable (got $got want ${want:-none}), not installing" >&2
  exit 0
fi

mkdir -p "$BIN_DIR"
install -m 0755 "$tmp" "$BIN"
echo "paprika $("$BIN" version 2>/dev/null) installed; run 'paprika auth login' once"
