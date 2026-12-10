#!/usr/bin/env bash
# Publish what is on main after an automatic upstream update.
set -euo pipefail
OLD="$(grep -m1 '"version"' src-tauri/tauri.conf.json | cut -d'"' -f4)"
NEW="${OLD%.*}.$(( ${OLD##*.} + 1 ))"
sed -i "0,/\"version\": \"$OLD\"/ s//\"version\": \"$NEW\"/" package.json src-tauri/tauri.conf.json
sed -i "0,/^version = \"$OLD\"/ s//version = \"$NEW\"/" src-tauri/Cargo.toml
cargo update --workspace --manifest-path src-tauri/Cargo.toml
sed -i "/releases\/download/ s/$OLD/$NEW/g" README.md
git commit -qam "release: v$NEW (upstream update)"
git push origin HEAD:main
GH_TOKEN="${DISPATCH_TOKEN:-$GH_TOKEN}" gh workflow run release.yml --ref main
sleep 30
RUN="$(gh run list --workflow release.yml --limit 1 --json databaseId -q '.[0].databaseId')"
GH_TOKEN="${DISPATCH_TOKEN:-$GH_TOKEN}" gh run watch "$RUN" --exit-status --interval 60 >/dev/null
gh release edit "v$NEW" --draft=false --latest   # the workflow leaves a draft
