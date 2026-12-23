#!/usr/bin/env bash
# Publish what is on main after an automatic upstream update.
set -euo pipefail
OLD="$(grep -m1 '"version"' src-tauri/tauri.conf.json | cut -d'"' -f4)"
NEW="${OLD%.*}.$(( ${OLD##*.} + 1 ))"
sed -i "0,/\"version\": \"$OLD\"/ s//\"version\": \"$NEW\"/" package.json src-tauri/tauri.conf.json
sed -i "0,/^version = \"$OLD\"/ s//version = \"$NEW\"/" src-tauri/Cargo.toml
cargo update --workspace --manifest-path src-tauri/Cargo.toml
sed -i -E "/releases\/download/ s/[0-9]+\.[0-9]+\.[0-9]+/$NEW/g" README.md  # whatever version it points at now
git commit -qam "release: v$NEW (upstream update)"
git push origin HEAD:main
GH_TOKEN="${DISPATCH_TOKEN:-$GH_TOKEN}" gh workflow run release.yml --ref main
sleep 30
RUN="$(gh run list --workflow release.yml --limit 1 --json databaseId -q '.[0].databaseId')"
# Poll rather than `gh run watch`: one server hiccup there would leave the release a draft.
for _ in $(seq 1 180); do
  RESULT="$(GH_TOKEN="${DISPATCH_TOKEN:-$GH_TOKEN}" gh run view "$RUN" --json status,conclusion -q '.status+":"+.conclusion' || true)"
  case "$RESULT" in completed:*) break ;; esac
  sleep 60
done
[ "$RESULT" = "completed:success" ] || { echo "::error::The release build ended as $RESULT"; exit 1; }
gh release edit "v$NEW" --draft=false --latest   # the workflow leaves a draft
