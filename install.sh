#!/usr/bin/env bash
#
# Builds the plugin and copies it into the Roblox Studio plugins folder.
#
# Roblox Studio runs under Wine here (Vinegar), so Rojo's `--plugin` flag cannot
# find the plugins folder itself. This script auto-detects the Vinegar/Wine
# prefix; override the destination either way:
#
#   ./install.sh /path/to/Plugins
#   ROBLOX_PLUGINS_DIR=/path/to/Plugins ./install.sh
set -euo pipefail

cd -- "$(dirname -- "$0")"

plugins_dir="${1:-${ROBLOX_PLUGINS_DIR:-}}"

if [[ -z "$plugins_dir" ]]; then
	# Vinegar (flatpak first, then the native package) stores the Wine prefix
	# under <data>/vinegar/prefixes/studio. Plugins live in
	# %LOCALAPPDATA%\Roblox\Plugins, i.e. .../AppData/Local/Roblox/Plugins.
	for prefix in \
		"$HOME/.var/app/org.vinegarhq.Vinegar/data/vinegar/prefixes/studio" \
		"$HOME/.local/share/vinegar/prefixes/studio"
	do
		[[ -d "$prefix/drive_c/users" ]] || continue
		roblox_dir=$(find "$prefix/drive_c/users" -maxdepth 4 -type d \
			-ipath '*/AppData/Local/Roblox' 2>/dev/null | head -n1)
		if [[ -n "$roblox_dir" ]]; then
			plugins_dir="$roblox_dir/Plugins"
			break
		fi
	done
fi

if [[ -z "$plugins_dir" ]]; then
	echo "error: could not find the Roblox Studio plugins folder." >&2
	echo "       Pass it explicitly: ./install.sh /path/to/Plugins" >&2
	echo "       (or set ROBLOX_PLUGINS_DIR)." >&2
	exit 1
fi

./build.sh

name=$(grep -m1 '"name"' default.project.json |
	sed -E 's/.*"name"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')
out="${name:-plugin}.rbxm"

mkdir -p "$plugins_dir"
cp -v "$out" "$plugins_dir/"
echo "Installed $out -> $plugins_dir"
