#!/usr/bin/env bash
# Usage: ./build.sh [--install]
#   --install  also copies the zip to the Factorio mods folder
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Releases are built from main only: dev holds unreleased work (docs/release_checklist.md).
BRANCH=$(git rev-parse --abbrev-ref HEAD)
if [[ "$BRANCH" != "main" ]]; then
    echo "Refusing to build: HEAD is '$BRANCH', not main. Build releases from a main checkout." >&2
    exit 1
fi

VERSION=$(grep '"version"' info.json | sed 's/.*"version": *"\(.*\)".*/\1/')
MOD_NAME="armor-adventure"
ZIP_NAME="${MOD_NAME}_${VERSION}.zip"
DIST_DIR="$SCRIPT_DIR/dist"

mkdir -p "$DIST_DIR"

echo "Building $ZIP_NAME from HEAD..."
git archive --format=zip --prefix="${MOD_NAME}/" HEAD -o "$DIST_DIR/$ZIP_NAME"

# The mod portal rejects zips with executable files. Keep dev tooling out with
# export-ignore in .gitattributes.
FORBIDDEN=$(unzip -Z1 "$DIST_DIR/$ZIP_NAME" | grep -iE '\.(exe|bat|cmd|ps1|sh|py|dll|vbs)$' || true)
if [[ -n "$FORBIDDEN" ]]; then
    rm "$DIST_DIR/$ZIP_NAME"
    echo "Refusing to build: the mod portal rejects these files. Add them to .gitattributes as export-ignore:" >&2
    echo "$FORBIDDEN" >&2
    exit 1
fi
echo "Built: $DIST_DIR/$ZIP_NAME"

if [[ "${1:-}" == "--install" ]]; then
    FACTORIO_MODS="$APPDATA/Factorio/mods"
    if [ -d "$FACTORIO_MODS" ]; then
        cp "$DIST_DIR/$ZIP_NAME" "$FACTORIO_MODS/"
        echo "Installed to $FACTORIO_MODS/$ZIP_NAME"
    else
        echo "Warning: Factorio mods folder not found at $FACTORIO_MODS"
    fi
fi
