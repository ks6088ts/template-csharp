#!/usr/bin/env bash
# Renames the template after "Use this template". Run it once, on a clean working tree.
# Usage: scripts/rename.sh <PascalCaseName> <command-name> [owner/repository]
# Example: scripts/rename.sh OrderTool order-tool contoso/order-tool
set -euo pipefail

cd "$(dirname "$0")/.."
name="${1:-}"
command_name="${2:-}"
repository="${3:-$(git remote get-url origin 2>/dev/null | sed -E 's#^.*github\.com[:/]##; s#\.git$##' || true)}"

if [[ ! "$name" =~ ^[A-Z][A-Za-z0-9]*(\.[A-Z][A-Za-z0-9]*)*$ ]] ||
  [[ ! "$command_name" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] ||
  [[ ! "$repository" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
  sed -n '2,4s/^# //p' "$0" >&2
  exit 1
fi
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Commit or stash local changes first." >&2
  exit 1
fi
if [[ ! -d src/TemplateCsharp.Core ]]; then
  echo "This repository has already been renamed." >&2
  exit 1
fi

# Build output keeps the old names.
rm -rf artifacts src/*/bin src/*/obj tests/*/bin tests/*/obj

# Lock files spell project names in lower case. This script keeps the old names.
export NAME="$name" COMMAND_NAME="$command_name" REPOSITORY="$repository"
git ls-files -z -- ':!scripts/rename.sh' ':!LICENSE' | xargs -0 perl -pi -e '
  s{ks6088ts/template-csharp}{$ENV{REPOSITORY}}g;
  s{TemplateCsharp}{$ENV{NAME}}g;
  s{templatecsharp}{lc $ENV{NAME}}ge;
  s{template-csharp}{$ENV{COMMAND_NAME}}g;'

for path in src/TemplateCsharp.* tests/TemplateCsharp.*; do
  for project in "$path"/*.csproj; do
    git mv "$project" "$path/$(basename "$project" | sed "s/TemplateCsharp/$name/")"
  done
  git mv "$path" "${path/TemplateCsharp/$name}"
done
git mv template-csharp.slnx "$command_name.slnx"

echo "Renamed to $name ($command_name) in $repository."
echo "Next: run 'make format ci-test', then follow docs/using-this-template.md."
