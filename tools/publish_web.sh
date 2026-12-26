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
# Browsers and GitHub keep files for ten minutes: the page asks version.txt whether it is
# stale, and the service worker must never store an old copy as if it were the new one.
BUILD="$(git rev-list --count HEAD)"
echo "$BUILD" > build/web/version.txt
python3 - "$BUILD" <<'PY'
import sys
page = 'build/web/index.html'
s = open(page).read()
assert s.count('__BUILD__') == 1
open(page, 'w').write(s.replace('__BUILD__', sys.argv[1]))
worker = 'build/web/index.service.worker.js'
s = open(worker).read()
for old, new in [
        ('cache.addAll(CACHED_FILES)', "cache.addAll(CACHED_FILES.map((f) => new Request(f, { cache: 'reload' })))"),
        ('await self.fetch(event.request)', "await self.fetch(event.request, { cache: 'no-cache' })"),
        ('await fetch(event.request)', "await fetch(event.request, { cache: 'no-cache' })")]:
    assert s.count(old) == 1, old
    s = s.replace(old, new)
open(worker, 'w').write(s)
PY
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
