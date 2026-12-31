#!/usr/bin/env bash
# The image follows its own release schedule, so install the SDK that global.json pins.
set -euo pipefail

if ! command -v make >/dev/null; then
  sudo apt-get update
  sudo apt-get install --yes --no-install-recommends make
fi

if ! dotnet --version >/dev/null 2>&1; then
  installer=$(mktemp)
  curl --fail --silent --show-error --location https://dot.net/v1/dotnet-install.sh --output "$installer"
  sudo bash "$installer" --jsonfile global.json --install-dir "$(dirname "$(readlink -f "$(command -v dotnet)")")"
  rm "$installer"
fi

make restore
