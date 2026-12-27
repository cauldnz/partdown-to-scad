#!/usr/bin/env python3
"""Tests the converter, src/partdown2scad.py: which sliders and dropdowns it makes, and that the customiser draws what the reader draws.

python3 test/convert.py          needs test/setup.sh first, but no 3D Builds"""
import re, sys, pathlib, tempfile, subprocess, os
here = pathlib.Path(__file__).resolve().parent; repo = here.parent; sys.path.insert(0, str(repo / "src"))
import partdown2scad as c

TEXT = '''partdown 3
part "Every kind of parameter" {
  // param old = 1 mm in 0..2 mm "Only a comment"
  param width: length = 70 mm in 30 mm..200 mm
  param depth: length = 50 mm in 30..200 mm
  param lean = 15 deg in 0..30 deg "Slope" // a comment after it
  param holes: count = 4 in 2 .. 8 "Number of holes"
  param rod = 3/4 inch in 1/2..2 inch
  param long = 10 cm in 50..200 mm "Length"
  param shift: length = -5 in -20..-1 "Shift"
  param fine: ratio = 0.123 in 0.1..0.2
  param shape: count = 0 in 0..2 "Shape of the pegs: 0 round, 1 six-sided, 2 square"
  param half: count = 1 in 0..1 "0 for the box, 1 for the lid"
  param screw_holes: count = 1 in 0..1 "Screw holes: 0 no, 1 yes"
  param few: count = 1 in 0..3 "Sides: 0 none, 1 one"
  param fixed = 2 mm "No range"
  param load = 20 N in 5..50 N "Load"
  sketch p on xy { o = rect(width, depth) }
  plate = extrude(p, 5 mm)
}
'''
WANT = ["// in mm", "width = 70; // [30:1:200]", "// in mm", "depth = 50; // [30:1:200]", "// Slope (degrees)", "lean = 15; // [0:1:30]",
        "// Number of holes", "holes = 4; // [2:1:8]", "// in inch", "rod = 0.75; // [0.5:0.05:2]", "// Length (cm)", "long = 10; // [5:1:20]",
        "// in mm", "shift = -5; // [-20:1:-1]", "fine = 0.123; // [0.1:0.001:0.2]",
        "// Shape of the pegs", "shape = 0; // [0:Round, 1:Six-sided, 2:Square]", "half = 1; // [0:For the box, 1:For the lid]",
        "screw_holes = 1; // [0:No, 1:Yes]", "// Sides: 0 none, 1 one", "few = 1; // [0:1:3]"]
bad = []
def expect(what, got, want):
    if got != want: bad.append(what); print(f"FAIL  {what}\n  got  {got}\n  want {want}")
    else: print(f"pass  {what}")

scad, sliders, fixed = c.convert(TEXT, title="Test", by="Me", licence="CC BY 4.0")
expect("sliders and dropdowns", scad[scad.index("/* [Parameters] */"):scad.index("/* [Hidden] */")].strip().split("\n")[1:], WANT)
expect("parameters that stay fixed", [p.name for p in fixed], ["fixed", "load"])
expect("the version in the customiser", re.findall(r"Partdown Reader ([\d.]+) \(c\)", scad), [c.version_of()])
said = subprocess.run(["node", str(here / "run.mjs"), str(repo / "examples/thumb_screw.part.txt"), os.path.join(tempfile.mkdtemp(), "o.stl")], capture_output=True, text=True); said = said.stdout + said.stderr
expect("the version the reader says", re.findall(r"PARTDOWN READER ([^\s\"]+)", said), [c.version_of()])
expect("the version at the top of the changelog", re.search(r"^## (\d+\.\d+\.\d+)", (repo / "CHANGELOG.md").read_text(), re.M)[1], c.version_of())
one_line = c.convert(" ".join(l for l in TEXT.split("\n") if "//" not in l))[1]
expect("text on one line", [p.name for p in one_line], ["width", "depth", "holes", "rod", "long", "shift", "fine", "shape", "half", "screw_holes", "few"])
expect("a parameter changed in the text", 'param rod = 1.5 inch in 1/2..2 inch' in c.set_params(TEXT, {"rod": 1.5}), True)
box = (repo / "examples/box_with_lid.part.txt").read_text()
expect("the box example", [p.name for p in c.convert(box)[1]], ["width", "depth", "height", "wall", "lid", "gap", "piece"])

# The customiser with a changed parameter draws the same solid as the reader with that parameter typed in.
def draw(scad_file, part, params=""):
    out = pathlib.Path(tempfile.mkdtemp()) / "o.stl"
    r = subprocess.run(["node", str(here / "run.mjs"), str(part), str(out), params], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(scad_file)))
    return c.box(out) if out.exists() else r.stdout[-300:]
tmp = pathlib.Path(tempfile.mkdtemp()); (tmp / "c.scad").write_text(c.set_sliders(c.convert(box)[0], {"width": 90, "depth": 60, "piece": 1}))
expect("the customiser and the reader draw the same", draw(tmp / "c.scad", "-"), draw(repo / "src/PartdownReader.scad", repo / "examples/box_with_lid.part.txt", "width = 90 mm, depth = 60 mm, piece = 1"))
sys.exit(bool(bad))
