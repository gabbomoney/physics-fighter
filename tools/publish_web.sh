#!/bin/bash
# Exports the web version and publishes it on the gh-pages branch (GitHub Pages).
# Needs: the "Web" export template, git access to origin. GODOT=/path/to/godot
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
REMOTE="$(git remote get-url origin)"
NAME="$(git config user.name)"
EMAIL="$(git config user.email)"
VERSION="$(git rev-parse --short HEAD)"
mkdir -p build/web
"$GODOT" --headless --path . --export-release Web build/web/index.html > build/export.log 2>&1
test -s build/web/index.wasm && test -s build/web/index.pck
SITE="$(mktemp -d)"
cp build/web/* "$SITE/"
touch "$SITE/.nojekyll"
cd "$SITE"
git init -q -b gh-pages
git add -A
git -c user.name="$NAME" -c user.email="$EMAIL" commit -q -m "Web build $VERSION"
# gh-pages only ever holds the latest generated build, so its history is replaced.
git push -q --force "$REMOTE" gh-pages
echo "Published web build $VERSION"
