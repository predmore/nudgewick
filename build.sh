#!/bin/bash
# Builds Nudgewick for AppLoad.
#
#   ./build.sh setup    once: installs Qt's Python package into .deps/venv (the only step that uses the network)
#   ./build.sh          builds dist/nudgewick/, dist/nudgewick-VERSION.zip and the package for Vellum
#   ./build.sh run      builds, then opens the game in a window on this computer
#   ./build.sh test     builds, then runs every test and draws the screens in preview/
#
# OUT=folder builds and tests in another folder than dist.
# Needs bash, zip and python3; the tests also need node.
set -euo pipefail
cd "$(dirname "$0")"

export LC_ALL=C.UTF-8 PYTHONDONTWRITEBYTECODE=1
export OUT=${OUT:-dist}
venv=.deps/venv
python=$venv/bin/python
packages=(pyside6-essentials==6.8.3)

setup() {
  if command -v uv >/dev/null; then
    uv venv --quiet --allow-existing --python '>=3.10,<3.14' "$venv"
    uv pip install --quiet --python "$python" "${packages[@]}"
  else
    python3 -m venv "$venv"
    "$python" -m pip install --quiet --disable-pip-version-check "${packages[@]}"
  fi
}

build() {
  local rcc version work
  rcc=$(find "$venv" -path '*PySide6/Qt/libexec/rcc' 2>/dev/null | head -1)
  if [ -z "$rcc" ]; then
    echo "no rcc: run ./build.sh setup" >&2
    exit 1
  fi
  version=$(cat VERSION)
  rm -rf "$OUT"
  mkdir -p "$OUT/nudgewick"
  work=$(mktemp -d)

  # 1. Everything in ui/ goes into one file, under the same names. It is an archive; nothing is compiled.
  {
    echo '<RCC><qresource prefix="/">'
    find ui -type f ! -name '.*' | sort | sed 's#.*#<file>&</file>#'
    echo '</qresource></RCC>'
  } > "$work/application.qrc"
  cp -R ui "$work/"
  "$rcc" --binary --compress-algo zlib -o "$OUT/nudgewick/resources.rcc" "$work/application.qrc"
  rm -rf "$work"

  # 2. The two files AppLoad reads beside it.
  cp manifest.json icon.png "$OUT/nudgewick/"

  # 3. The same folder as a ZIP, to install by hand, and as a package for Vellum.
  (cd "$OUT" && zip -qrX "nudgewick-$version.zip" nudgewick)
  "$python" tools/package.py
  ls -l "$OUT"/*.zip "$OUT"/*.apk
}

case "${1:-}" in
  setup) setup ;;
  '') build ;;
  run) build; "$python" tools/run.py "${@:2}" ;;
  test) build; bash tests/run.sh ;;
  *) echo "usage: ./build.sh [setup | run | test]" >&2; exit 2 ;;
esac
