#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
PY="${PYTHON:-python3}"
export PYINSTALLER_CONFIG_DIR="$ROOT/build_out/pyi-cache"
export CLANG_MODULE_CACHE_PATH="$ROOT/build_out/modules"
export PYTHONDONTWRITEBYTECODE=1
mkdir -p build_out/Slot.iconset
clang -fobjc-arc -framework AppKit macos/icon.m -o build_out/icon
build_out/icon
"$PY" macos/pack_icon.py
cp macos/SlotwaveEngine.spec.in build_out/SlotwaveEngine.spec
"$PY" -m PyInstaller build_out/SlotwaveEngine.spec --noconfirm --distpath build_out/dist --workpath build_out/work
bash macos/finish.sh
