#!/usr/bin/env bash
# Installs the pinned Rojo and Luau binaries used to build and test this repo.
# Rojo 7.4.4, Luau 0.679. Both are official upstream releases from GitHub.
set -euo pipefail

ROJO_VERSION="7.4.4"
LUAU_VERSION="0.679"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"

if [ ! -x ./rojo ]; then
  echo "Downloading Rojo $ROJO_VERSION"
  curl -sSL -o rojo.zip \
    "https://github.com/rojo-rbx/rojo/releases/download/v${ROJO_VERSION}/rojo-${ROJO_VERSION}-linux-x86_64.zip"
  unzip -o rojo.zip rojo >/dev/null
  chmod +x rojo
fi
./rojo --version

if [ ! -x ./luau ]; then
  echo "Downloading Luau $LUAU_VERSION"
  curl -sSL -o luau.zip \
    "https://github.com/luau-lang/luau/releases/download/${LUAU_VERSION}/luau-ubuntu.zip"
  unzip -o luau.zip >/dev/null
  chmod +x luau luau-compile 2>/dev/null || true
fi
./luau --version 2>/dev/null || true

echo "tooling ready"
