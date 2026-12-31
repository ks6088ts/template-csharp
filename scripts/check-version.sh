#!/usr/bin/env bash
# Fails unless the argument is a release version. Usage: scripts/check-version.sh 1.2.3
set -euo pipefail

semver='^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$'
if [[ ! "${1:-}" =~ $semver ]]; then
  echo "'${1:-}' is not a version such as 1.2.3 or 1.2.3-rc.1 (without 'v')." >&2
  exit 1
fi
