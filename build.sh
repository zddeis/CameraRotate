#!/usr/bin/env bash
#
# Builds the plugin into <ProjectName>.rbxm at the project root.
#
# The plugin name is read from the "name" field in default.project.json.
#
# Note: `rojo build --plugin` (which both builds AND copies into Studio's
# plugins folder) is not supported on Linux, so building and installing are
# separate steps here. Use ./build.sh to build, ./install.sh to build + copy
# into the Studio plugins folder.
set -euo pipefail

cd -- "$(dirname -- "$0")"

if ! command -v rojo >/dev/null 2>&1; then
	echo "error: 'rojo' was not found on PATH." >&2
	echo "       Run 'rokit install' first (Rokit adds its shims to ~/.rokit/bin)." >&2
	exit 1
fi

name=$(grep -m1 '"name"' default.project.json |
	sed -E 's/.*"name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')
out="${name:-plugin}.rbxm"

rojo build default.project.json -o "$out"
echo "Built $out"
