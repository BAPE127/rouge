#!/bin/sh
# Build runeborn.love and the PortMaster zip (dist/runeborn.zip).
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
rm -rf dist/stage dist/runeborn.zip dist/runeborn.love
mkdir -p dist/stage/runeborn/conf
# the game archive: main.lua at the zip root, no tools/test code
zip -q -9 -r dist/runeborn.love main.lua conf.lua src assets -x "src/test/*" -x "*/__pycache__/*"
cp dist/runeborn.love dist/stage/runeborn/runeborn.love
cp port/Runeborn.sh dist/stage/Runeborn.sh
cp port/runeborn/runeborn.gptk dist/stage/runeborn/
cp port/port.json dist/stage/port.json
cp README.md dist/stage/runeborn/README.md
[ -f port/screenshot.png ] && cp port/screenshot.png dist/stage/runeborn/screenshot.png
[ -f port/cover.png ] && cp port/cover.png dist/stage/runeborn/cover.png
cp assets/fonts/*.txt dist/stage/runeborn/ 2>/dev/null || true
touch dist/stage/runeborn/conf/.keep
chmod +x dist/stage/Runeborn.sh
(cd dist/stage && zip -q -9 -r ../runeborn.zip .)
ls -la dist/runeborn.love dist/runeborn.zip
