#!/usr/bin/env python3
"""Tests the converter, src/partdown2scad.py: which sliders it makes, and that the customiser draws what the reader draws.

python3 test/convert.py          needs test/setup.sh first, but no 3D Builds"""
import sys, pathlib, tempfile, subprocess, os
here = pathlib.Path(__file__).resolve().parent; repo = here.parent; sys.path.insert(0, str(repo / "src"))
import partdown2scad as c

TEXT = '''partdown 3
part "Every kind of size" {
  // param old = 1 mm in 0..2 mm "Only a comment"
  param width: length = 70 mm in 30 mm..200 mm
  param depth: length = 50 mm in 30..200 mm
  param lean = 15 deg in 0..30 deg "Slope" // a comment after it
  param holes: count = 4 in 2 .. 8 "Number of holes"
  param rod = 3/4 inch in 1/2..2 inch
  param long = 10 cm in 50..200 mm "Length"
  param shift: length = -5 in -20..-1 "Shift"
  param fine: ratio = 0.123 in 0.1..0.2
  param fixed = 2 mm "No range"
  param load = 20 N in 5..50 N "Load"
  sketch p on xy { o = rect(width, depth) }
  plate = extrude(p, 5 mm)
}
'''
WANT = ["// Width (mm)", "width = 70; // [30:1:200]", "// Depth (mm)", "depth = 50; // [30:1:200]", "// Slope (degrees)", "lean = 15; // [0:1:30]",
        "// Number of holes", "holes = 4; // [2:1:8]", "// Rod (inch)", "rod = 0.75; // [0.5:0.05:2]", "// Length (cm)", "long = 10; // [5:1:20]",
        "// Shift (mm)", "shift = -5; // [-20:1:-1]", "// Fine", "fine = 0.123; // [0.1:0.001:0.2]"]
bad = []
def expect(what, got, want):
    if got != want: bad.append(what); print(f"FAIL  {what}\n  got  {got}\n  want {want}")
    else: print(f"pass  {what}")

scad, sliders, fixed = c.convert(TEXT, title="Test", by="Me", licence="CC BY 4.0")
expect("sliders", scad[scad.index("/* [Sizes] */"):scad.index("/* [Hidden] */")].strip().split("\n")[1:], WANT)
expect("sizes without a slider", [p.name for p in fixed], ["fixed", "load"])
one_line = c.convert(" ".join(l for l in TEXT.split("\n") if "//" not in l))[1]
expect("text on one line", [p.name for p in one_line], ["width", "depth", "holes", "rod", "long", "shift", "fine"])
expect("a size changed in the text", 'param rod = 1.5 inch in 1/2..2 inch' in c.set_sizes(TEXT, {"rod": 1.5}), True)
box = (repo / "examples/box_with_lid.part.txt").read_text()
expect("the box example", [p.name for p in c.convert(box)[1]], ["width", "depth", "height", "wall", "lid", "gap", "half"])

# The customiser at a changed size draws the same solid as the reader with that size typed in.
def draw(scad_file, part, sizes=""):
    out = pathlib.Path(tempfile.mkdtemp()) / "o.stl"
    r = subprocess.run(["node", str(here / "run.mjs"), str(part), str(out), sizes], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(scad_file)))
    return c.box(out) if out.exists() else r.stdout[-300:]
tmp = pathlib.Path(tempfile.mkdtemp()); (tmp / "c.scad").write_text(c.set_sliders(c.convert(box)[0], {"width": 90, "depth": 60, "half": 1}))
expect("the customiser and the reader draw the same", draw(tmp / "c.scad", "-"), draw(repo / "src/PartdownReader.scad", repo / "examples/box_with_lid.part.txt", "width = 90 mm, depth = 60 mm, half = 1"))
sys.exit(bool(bad))
