#!/usr/bin/env bash
# Fetches what the tests need into test/.cache: BOSL2 at the version MakerWorld runs (2.0.716), and the four typefaces 3D Builds letters with.
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p .cache/fonts
if [ ! -d .cache/BOSL2 ]; then git clone -q https://github.com/BelfrySCAD/BOSL2 .cache/BOSL2; git -C .cache/BOSL2 checkout -q 9ebe0ab1; fi
F=https://raw.githubusercontent.com/google/fonts/main/ofl
get() { [ -s ".cache/fonts/$1" ] || curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o ".cache/fonts/$1" "$2"; }
get Poppins-Medium.ttf "$F/poppins/Poppins-Medium.ttf"
get Poppins-Bold.ttf "$F/poppins/Poppins-Bold.ttf"
get Lora.ttf "$F/lora/Lora%5Bwght%5D.ttf"
get GeistMono.ttf "$F/geistmono/GeistMono%5Bwght%5D.ttf"
npm ci --silent
