#!/usr/bin/env bash
#
# Full rebuild pipeline for this plugin:
#
#   wally install -> rojo sourcemap -> wally-package-types -> stylua -> selene
#   -> build -> install into Studio
#
# Usage:
#   ./rebuild.sh               # everything, including the Studio install step
#   ./rebuild.sh --no-install  # everything except copying into Studio's plugins
set -euo pipefail

cd -- "$(dirname -- "$0")"

# Rokit puts its tool shims (rojo/wally/stylua/selene) here.
if [[ -d "$HOME/.rokit/bin" ]]; then
	export PATH="$HOME/.rokit/bin:$PATH"
fi

usage() {
	cat <<'EOF'
Usage: ./rebuild.sh [--no-install]

Runs the full pipeline:
  wally install -> rojo sourcemap -> wally-package-types -> stylua -> selene
  -> build -> install

Options:
  --no-install   Skip copying the built plugin into the Studio plugins folder.
  -h, --help     Show this help.
EOF
}

install=1
for arg in "$@"; do
	case "$arg" in
		--no-install) install=0 ;;
		-h | --help)
			usage
			exit 0
			;;
		*)
			echo "error: unknown option '$arg'" >&2
			usage >&2
			exit 1
			;;
	esac
done

for tool in wally rojo wally-package-types stylua selene; do
	if ! command -v "$tool" >/dev/null 2>&1; then
		echo "error: '$tool' was not found on PATH." >&2
		echo "       Run 'rokit install' first (Rokit adds its shims to ~/.rokit/bin)." >&2
		exit 1
	fi
done

echo "==> wally install"
wally install

echo "==> rojo sourcemap"
rojo sourcemap default.project.json -o sourcemap.json

echo "==> wally-package-types"
wally-package-types --sourcemap sourcemap.json Packages/

echo "==> stylua src"
stylua src

echo "==> selene src"
selene src

# install.sh builds too, so only call one of the two to avoid building twice.
if [[ "$install" -eq 1 ]]; then
	echo "==> build + install"
	./install.sh
else
	echo "==> build"
	./build.sh
fi

echo "Done."
