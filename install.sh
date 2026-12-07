#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")"
bin="$HOME/.local/bin"
data="$HOME/.local/share/wallfx"
mkdir -p "$bin" "$data/shaders"
install -m 755 bin/wallfx bin/wallfx-noctalia "$bin/"
install -m 644 LICENSE quickshell/shell.qml "$data/"
install -m 644 quickshell/shaders/wallfx.frag quickshell/shaders/wallfx.v15.frag.qsb "$data/shaders/"
printf 'Installed WallFX in %s. Run %s/wallfx instalar to set up BiRefNet.\n' "$data" "$bin"
