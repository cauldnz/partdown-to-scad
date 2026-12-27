#!/usr/bin/env bash
# Fetches what the tests need into test/.cache: BOSL2 at the version MakerWorld runs (2.0.716), the four typefaces 3D Builds letters with, and
# Liberation Sans, which stands in for MakerWorld's own font. Then the Python packages that compare a drawing with 3D Builds.
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p .cache/fonts
if [ ! -d .cache/BOSL2 ]; then git clone -q https://github.com/BelfrySCAD/BOSL2 .cache/BOSL2; git -C .cache/BOSL2 checkout -q 9ebe0ab1; fi
F=https://raw.githubusercontent.com/google/fonts/main/ofl
get() { [ -s ".cache/fonts/$1" ] || curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o ".cache/fonts/$1" "$2"; }
get Poppins-Medium.ttf "$F/poppins/Poppins-Medium.ttf"
get Poppins-Bold.ttf "$F/poppins/Poppins-Bold.ttf"
get Lora.ttf "$F/lora/Lora%5Bwght%5D.ttf"
get GeistMono.ttf "$F/geistmono/GeistMono%5Bwght%5D.ttf"
L=https://raw.githubusercontent.com/mozilla/pdf.js/v4.0.379/external/standard_fonts
get LiberationSans-Bold.ttf "$L/LiberationSans-Bold.ttf"
get LiberationSans-Regular.ttf "$L/LiberationSans-Regular.ttf"
npm ci --silent
python3 -c "import numpy, igl" 2>/dev/null || python3 -m pip install -q numpy libigl || echo "To compare with 3D Builds (PD_KERNEL), test/check.py and test/scoreboard.py, run: pip install numpy libigl"
