#!/usr/bin/env bash
# Builds a release: runs the tests, compiles the mod, writes configFormats.json and packs it with README.md and LICENSE into
# build/release/character-plus-<nexus version>.zip with hlx/mods/character-plus/ inside (for Vortex or extracting
# into the Farever folder). The version comes from src/characterplus/Version.hx. If MAX_GAME_VERSION is set, the zip also
# holds mod.info with maxGameVersion and the Nexus version gets the suffix -max<game version>.
#
# Release steps:
#   1. Set VERSION in src/characterplus/Version.hx (x.y.Z fix, x.Y.0 feature, X.0.0 big change) and MAX_GAME_VERSION
#      (newest tested Farever version, "" for no limit).
#   2. ./release.sh
#   3. Install the zip on the gaming PC (extract into the Farever folder or add it in Vortex), start the game,
#      open the character selection.
#   4. git commit, git tag v<version>
#   5. Nexus Mods: upload the zip with the printed Nexus version, add a changelog line.
set -euo pipefail
cd "$(dirname "$0")"

version="$(sed -n 's/.*var VERSION = "\(.*\)".*/\1/p' src/characterplus/Version.hx)"
[ -n "$version" ] || { echo "No VERSION in src/characterplus/Version.hx"; exit 1; }
max_game="$(sed -n 's/.*var MAX_GAME_VERSION = "\(.*\)".*/\1/p' src/characterplus/Version.hx)"
[[ -z "$max_game" || "$max_game" =~ ^[0-9]+(\.[0-9]+){0,3}$ ]] || { echo "MAX_GAME_VERSION must be 1-4 numbers separated by dots: $max_game"; exit 1; }
nexus_version="$version${max_game:+-max$max_game}"
[ -d vendor/hlx-core ] || { echo "vendor/hlx-core missing: git clone --depth 1 https://github.com/hlx-framework/hlx-core.git vendor/hlx-core"; exit 1; }

haxe test.hxml
haxe compile.hxml 2>&1 | grep -v "initialization macros" || true
[ -f build/character-plus/character-plus.hl ] || { echo "Build failed: build/character-plus/character-plus.hl missing"; exit 1; }

stage="build/release/stage/hlx/mods/character-plus"
rm -rf build/release/stage
mkdir -p "$stage"
cp build/character-plus/character-plus.hl "$stage/"
haxe formats.hxml "$stage/configFormats.json" > /dev/null
cp README.md LICENSE "$stage/"
[ -z "$max_game" ] || printf 'maxGameVersion=%s\n' "$max_game" > "$stage/mod.info"

zip="build/release/character-plus-$nexus_version.zip"
rm -f "$zip"
python3 - "$zip" build/release/stage <<'PY'
import os, sys, zipfile
out, root = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for folder, _, files in os.walk(root):
        for name in sorted(files):
            path = os.path.join(folder, name)
            z.write(path, os.path.relpath(path, root).replace(os.sep, "/"))
PY
rm -rf build/release/stage
echo "release: $zip"
echo "Nexus version: $nexus_version"
python3 -c "import zipfile,sys; [print('  ' + n) for n in zipfile.ZipFile(sys.argv[1]).namelist()]" "$zip"
