#!/bin/bash
set -euo pipefail
tag=synapse-ota
base="https://github.com/$GITHUB_REPOSITORY/releases/download/$tag"
ipa=$(basename feed/*.ipa)
version=$(jq -er '.apps[0].versions[0].version' feed/source.json)
if ! gh release view "$tag" >/dev/null 2>&1; then
  gh release create "$tag" --latest=false --target "$GITHUB_SHA" --title "Synapse Beta · SideStore" \
    --notes "Add $base/source.json in SideStore. Keep Extensions when installing. Unsigned iPhoneOS builds."
fi
assets=$(gh release view "$tag" --json assets --jq '.assets[].name')
if grep -Fxq source.json <<<"$assets"; then
  gh release download "$tag" -p source.json -O previous.json
  old=$(jq -er '.apps[0].versions[0].version' previous.json)
  if [ "$old" = "$version" ]; then
    test "$(jq -r '.apps[0].versions[0].sha256' previous.json)" = "$(sha256sum "feed/$ipa"|cut -d' ' -f1)"
    echo "Version already published"
    exit 0
  fi
  dpkg --compare-versions "$version" gt "$old"
fi
verify_public() {
  for delay in 0 4 10 20 35; do
    sleep "$delay"
    if curl -fsSL --max-time 45 "$base/$1" -o downloaded && cmp -s downloaded "feed/$1"; then
      echo "Public download verified $1"
      return 0
    fi
  done
  return 1
}
for asset in "$ipa" Synapse.png; do
  if ! grep -Fxq "$asset" <<<"$assets"; then gh release upload "$tag" "feed/$asset"; fi
  verify_public "$asset"
done
# The fixed feed URL changes only after the versioned binary is available.
gh release upload "$tag" feed/source.json --clobber
verify_public source.json
sha256sum "feed/$ipa"
# Publish a predictable, version-specific Safari download alongside the feed.
alias_name="Synapse-$version.ipa"
if [[ "$alias_name" != "$ipa" ]]; then
  cp "feed/$ipa" "feed/$alias_name"
  if ! grep -Fxq "$alias_name" <<<"$assets"; then gh release upload "$tag" "feed/$alias_name"; fi
  verify_public "$alias_name"
fi
