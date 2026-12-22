#!/usr/bin/env bash
# Installs the app published by .github/workflows/fork-build.yml.
# Usage: ./scripts/install-fork-build.sh [owner/repo]   (default: the origin remote)
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
repo="${1:-$(git remote get-url origin | sed -E 's#^(https://github.com/|git@github.com:)##; s#\.git$##')}"
dst="/Applications/supacode.app"

# -a: include ancestors, so running this inside Supacode is caught too.
if pgrep -ax supacode >/dev/null; then
  echo "error: Supacode is running. Quit it, then re-run." >&2
  exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

gh release view fork-latest -R "$repo" --json name,body -q '.name + "\n" + .body'
gh release download fork-latest -R "$repo" -p supacode-fork.app.zip -D "$work"
# Only accept a zip that this repo's workflow built from main.
gh attestation verify "$work/supacode-fork.app.zip" -R "$repo" \
  --signer-workflow "$repo/.github/workflows/fork-build.yml" --source-ref refs/heads/main
ditto -x -k "$work/supacode-fork.app.zip" "$work/app"
src="$work/app/supacode.app"
codesign --verify --deep --strict "$src"

# Stage beside the destination so a failed copy never leaves it missing.
staged="/Applications/.supacode-staged.app"
rm -rf "$staged"
ditto "$src" "$staged"
rm -rf "$dst"
mv "$staged" "$dst"
echo "installed $dst"
