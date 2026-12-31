#!/usr/bin/env bash
# Publishes a self-contained executable, checks that it runs, and archives it.
# CI and the release workflow both use this script, so every pull request tests it.
# Usage: scripts/package.sh <version> [runtime identifier]
set -euo pipefail

cd "$(dirname "$0")/.."
version="${1:-}"
bash scripts/check-version.sh "$version"

name=template-csharp
host_rid=$(dotnet --info | awk '$1 == "RID:" { print $2; exit }' | tr -d '\r')
rid="${2:-$host_rid}"
package="$name-v$version-$rid"
staging="artifacts/staging/$package"
executable="$staging/$name"
[[ "$rid" != win-* ]] || executable+=.exe

rm -rf "$staging"
mkdir -p "$staging" artifacts/dist
# Both `--runtime` and PublishSingleFile change what the lock file must contain, so
# restoring with them fails in locked mode. SelfContained alone fetches the runtime.
dotnet restore src/TemplateCsharp.Cli --locked-mode -p:RuntimeIdentifier="$rid" -p:SelfContained=true
dotnet publish src/TemplateCsharp.Cli --no-restore --configuration Release \
  --runtime "$rid" --self-contained --output "$staging" \
  -p:PublishSingleFile=true -p:Version="$version" -p:ContinuousIntegrationBuild=true

if [[ "$rid" == "$host_rid" ]]; then
  output=$("$executable" --version | tr -d '\r')
  # The SDK appends "+<commit>" in a Git checkout.
  if [[ "${output%%+*}" != "$version" ]]; then
    echo "Expected version $version, got '$output'." >&2
    exit 1
  fi
else
  echo "Not running $executable: it is for $rid and this machine is $host_rid."
fi

cp README.md LICENSE "$staging/"
if [[ "$rid" == win-* ]]; then
  archive="artifacts/dist/$package.zip"
  rm -f "$archive"
  if command -v 7z >/dev/null; then
    (cd artifacts/staging && 7z a -tzip "../dist/$package.zip" "$package" >/dev/null)
  else
    (cd artifacts/staging && zip -qr "../dist/$package.zip" "$package")
  fi
else
  archive="artifacts/dist/$package.tar.gz"
  tar -C artifacts/staging -czf "$archive" "$package"
fi
echo "Created $archive"
