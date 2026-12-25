#!/usr/bin/env bash
set -euo pipefail

: "${TELEGRAM_PPC_CI_ROOT:?TELEGRAM_PPC_CI_ROOT is required}"
: "${TELEGRAM_PPC_NLOHMANN_JSON_VERSION:=v3.11.3}"

common_root="$TELEGRAM_PPC_CI_ROOT/deps/common"
include_dir="$common_root/include/nlohmann"

mkdir -p "$include_dir"

if [ ! -f "$include_dir/json.hpp" ]; then
  curl -fsSL --retry 3 \
    "https://raw.githubusercontent.com/nlohmann/json/${TELEGRAM_PPC_NLOHMANN_JSON_VERSION}/single_include/nlohmann/json.hpp" \
    -o "$include_dir/json.hpp"
fi

if [[ "$TELEGRAM_PPC_NLOHMANN_JSON_VERSION" == v3.11.3 ]]; then
  sha256=9bea4c8066ef4a1c206b2be5a36302f8926f7fdc6087af5d20b417d0cf103ea6
else
  sha256=${TELEGRAM_PPC_NLOHMANN_JSON_SHA256:?Provide the checksum for the selected JSON version}
fi
printf '%s  %s\n' "$sha256" "$include_dir/json.hpp" | shasum -a 256 -c -

echo "TELEGRAM_PPC_DEPENDENCY_ROOTS=$common_root" >> "$GITHUB_ENV"
