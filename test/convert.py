#!/usr/bin/env python3
"""Tests the converter, src/partdown2scad.py: which sliders and dropdowns it makes, and that the customiser draws what the reader draws.

python3 test/convert.py          needs test/setup.sh first, but no 3D Builds"""
import collections, itertools, re, struct, sys, pathlib, tempfile, subprocess, os
from concurrent.futures import ThreadPoolExecutor
from unittest.mock import patch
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

# Names that the drawing code uses for itself: a parameter may have them too.
own = 'partdown 3 part "Names" { param N = 40 mm in 20..60 mm param seg = 30 mm in 20..60 mm param show = 5 mm in 2..10 mm sketch s on xy { a = rect(N, seg) } b = extrude(s, show) }'
(tmp / "own.scad").write_text(c.set_sliders(c.convert(own)[0], {"N": 50, "seg": 25, "show": 8}))
expect("parameters with the drawing code's own names", draw(tmp / "own.scad", "-"), (50, 25, 8))

# Words that people type themselves
tag = (repo / "examples/name_tag.part.txt").read_text(); tag_scad = c.convert(tag, words=[c.words_of("words=HELLO:Your words:length - 20", tag)])[0]
def tagged(words, **values): (tmp / "t.scad").write_text(c.set_sliders(tag_scad, {"words": ("HELLO", words), **values})); return draw(tmp / "t.scad", "-")
def letters(words, **values):
    """The box round the raised letters: everything more than 3 mm up."""
    (tmp / "t.scad").write_text(c.set_sliders(tag_scad, {"words": ("HELLO", words), **values})); out = tmp / "t.stl"
    subprocess.run(["node", str(here / "run.mjs"), "-", str(out)], capture_output=True, env=dict(os.environ, PD_SCAD=str(tmp / "t.scad")))
    top = [t[k:k+3] for t in struct.iter_unpack("<12fH", out.read_bytes()[84:]) for k in (3, 6, 9) if t[k+2] > 3.5]; return max(v[0] for v in top) - min(v[0] for v in top)
expect("the text box", "// Your words\nwords = \"HELLO\";\n" in tag_scad, True)
expect("other words", 5 < letters("Io") < 25 < letters("HELLO") < 60, True)
expect("a quote and a backslash in the words", letters('O"N\\') > 15, True)
expect("a long name fits, on a short tag too", (letters(c.LONG) < 60.5, letters(c.LONG, length=50) < 30.5), (True, True))
expect("no words", tagged(""), (80, 24, 3))

# Several parts in one customiser
part = lambda n: (repo / f"examples/{n}.part.txt").read_text()
sign = c.convert_several([[part("sign_plate"), part("sign_words")]], words=[c.words_of("words=WORKSHOP:Your words:length - 16", part("sign_words"))])
expect("two parts drawn together share their settings", [p.name for p in sign[1]], ["length", "height"])
expect("the plate and its words", c.draws(sign[0], {"length": 90, "words": ("WORKSHOP", "SHED")}), ((90, 40, 4), ""))
expect("each part in its own colour", [len(re.findall(re.escape(q), sign[0])) for q in ('color \\"#1f7f86\\"', 'color \\"#f4efe2\\"')], [1, 1])
tub = c.convert_several([[part("tub")], [part("tub_lid")]])
expect("the dropdown of pieces", "piece = 0; // [0:Tub, 1:Lid]" in tub[0], True)
expect("the piece that was picked", [c.draws(tub[0], {"piece": i, "width": 80})[0] for i in (0, 1)], [(80, 80, 40), (80, 80, 8)])
(tmp / "tub.scad").write_text(c.set_sliders(tub[0], {"piece": 1})); said = subprocess.run(["node", str(here / "run.mjs"), "-", str(tmp / "o.stl")], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(tmp / "tub.scad")))
expect("only that piece is worked out", re.findall(r"PARTDOWN READ (\w+)", said.stdout + said.stderr), ["Lid"])
try: c.shared([part("tub"), part("tub_lid").replace("param width = 60", "param width = 70")]); clash = ""
except SystemExit as e: clash = str(e)
expect("a shared parameter with two values", clash.startswith("width is 60 mm in one part and 70 mm in Lid"), True)

# #38: neither slider on its own lost the bore, but the two ends together did.
# Use the old jaw limit to reproduce that failure, without changing the example.
ring = (repo / "examples/pump_ring.part.txt").read_text()
old_ring = ring.replace("jaw = 48 mm in 30..48", "jaw = 48 mm in 30..60")
old_scad, old_sliders, _ = c.convert(old_ring)
mixed = {"inner_d": 50, "jaw": 60}
expect("check tries the mixed ends that lost the bore", mixed in [v for _, v in c.check_cases(old_sliders)], True)

def render(scad, params):
    with tempfile.TemporaryDirectory() as d:
        src, out = pathlib.Path(d) / "c.scad", pathlib.Path(d) / "o.stl"
        src.write_text(c.set_sliders(scad, params))
        r = subprocess.run(["node", str(here / "run.mjs"), "-", str(out)], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(src)))
        return r.stdout + r.stderr, out.read_bytes() if out.exists() else b""

log, _ = render(old_scad, mixed)
expect("mixed ends get the plate, with the reason", re.findall(r'PARTDOWN ERROR ([^"\n]*)', log)[:1], ["fy: sqrt of a negative number (-375)"])
with patch.object(c, "check_cases", return_value=[("mixed ends", mixed)]):
    expect("the checker rejects that export", c.check(old_ring, old_scad, old_sliders), False)
expect("an OpenSCAD warning isn't an error", c.render_problem("WARNING: example"), None)

# Draw every corner of the new ranges. Check the bore is still open and every
# mesh edge belongs to two triangles; an STL with a filled bore also has a box.
ring_scad, ring_sliders, _ = c.convert(ring)
def ring_corner(values):
    params = dict(zip((p.name for p in ring_sliders), values))
    log, data = render(ring_scad, params)
    if c.render_problem(log) or "PARTDOWN ERROR" in log or not data:
        return params, "couldn't draw"
    tris = [tuple(tuple(t[k:k+3]) for k in (3, 6, 9)) for t in struct.iter_unpack("<12fH", data[84:])]
    if not tris: return params, "empty STL"
    edges = collections.Counter(tuple(sorted((t[i], t[(i+1)%3]))) for t in tris for i in range(3))
    if any(n != 2 for n in edges.values()): return params, "mesh edge not shared by two triangles"
    z = max(v[2] for t in tris for v in t)
    for t in tris:
        if not all(abs(v[2] - z) < 1e-5 for v in t): continue
        # The 2D origin must not be inside a top-face triangle.
        cross = [t[i][0]*t[(i+1)%3][1] - t[i][1]*t[(i+1)%3][0] for i in range(3)]
        if abs(sum(cross)) > 1e-6 and (min(cross) >= -1e-6 or max(cross) <= 1e-6):
            return params, "bore covered at the centre"
    return None

corners = itertools.product(*[(p.low, p.high) for p in ring_sliders])
with ThreadPoolExecutor(max_workers=4) as ex:
    failed = [result for result in ex.map(ring_corner, corners) if result is not None]
expect("the pump ring has an open bore and closed mesh at all 32 corners", failed, [])
sys.exit(bool(bad))
