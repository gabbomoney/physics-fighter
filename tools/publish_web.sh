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
import os, shutil, sys
build = sys.argv[1]
# A new name for every build: a cached package can never pass for the new one.
# The plain index.pck stays for pages opened before this scheme existed.
pack = f'index.{build}.pck'
for name in os.listdir('build/web'):
    if name.startswith('index.') and name.endswith('.pck') and name != 'index.pck':
        os.remove(os.path.join('build/web', name))
shutil.copy('build/web/index.pck', os.path.join('build/web', pack))
page = 'build/web/index.html'
s = open(page).read()
assert s.count('__BUILD__') == 1
assert s.count('"index.pck":') == 1 and s.count('"executable":"index"') == 1
s = s.replace('__BUILD__', build).replace('"index.pck":', f'"{pack}":')
view = '<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0">'
assert s.count(view) == 1
s = s.replace(view, '<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0, viewport-fit=cover">\n'
    '\t\t<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">\n\t\t<script>\n' + open('web/head.js').read() + '</script>')
s = s.replace('#canvas {\n\tdisplay: block;\n}', '#canvas {\n\tdisplay: block;\n\tposition: fixed;\n\tleft: 0;\n\ttop: 0;\n}')
assert 'position: fixed' in s
s = s.replace('"executable":"index"', f'"executable":"index","mainPack":"{pack}"')
open(page, 'w').write(s)
worker = 'build/web/index.service.worker.js'
s = open(worker).read()
for old, new in [
        ('"index.wasm","index.pck"', f'"index.wasm","{pack}"'),
        ('cache.addAll(CACHED_FILES)', "cache.addAll(CACHED_FILES.map((f) => new Request(f, { cache: 'reload' })))"),
        ('await self.fetch(event.request)', "await self.fetch(event.request, { cache: 'no-cache' })"),
        ('await fetch(event.request)', "await fetch(event.request, { cache: 'no-cache' })")]:
    assert s.count(old) == 1, old
    s = s.replace(old, new)
open(worker, 'w').write(s)
PY
[ -n "$ONLY_BUILD" ] && { echo "Built $BUILD, not published"; exit 0; }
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
