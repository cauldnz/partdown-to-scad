#!/usr/bin/env python3
"""Values that 3D Builds refuses: the reader must show its error plate and say what is wrong, not draw something else.

python3 test/refused.py          needs test/setup.sh first, but no 3D Builds"""
import os, pathlib, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
here = pathlib.Path(__file__).resolve().parent
BOX = "sketch s on xy { o = rect(40 mm, 30 mm) }\n b = extrude(s, 10 mm)\n "
shape = lambda s: f"sketch s on xy {{ o = {s} }}\n b = extrude(s, 10 mm)"
size, least = "s: a size must be more than 0, and this is ", lambda n, v: f"a count must be a whole number, {n} or more, and this is {v}"
CASES = {  # what the part says: what the plate says, or None for a part that must be drawn
    "let h = sqrt(30 mm * 30 mm - 40 mm * 40 mm)\n " + shape("rect(30 mm, h)"): "h: sqrt of a negative number (-700)",
    "let h = sqrt(30 mm * 30 mm - 40 mm * 40 mm)\n " + shape("rect(30 mm, 20 mm)"): "h: sqrt of a negative number (-700)",
    "let a = asin(1.5)\n " + shape("rect(30 mm, 20 mm, turn: a)"): "a: asin takes a number from -1 to 1, and this is 1.5",
    "let t = tan(90 deg)\n " + shape("rect(30 mm, 20 mm)"): "t: tan of 90 degrees has no value",
    "let n = 0\n let w = 30 mm / n\n " + shape("rect(w, 20 mm)"): "w: this divides by zero",
    shape("polygon(plot(t, from: 0, to: 3, count: 4, at: [t * 10 mm, sqrt(2 - t) * 10 mm]))"): "s: sqrt of a negative number (-1)",
    shape("rect(-10 mm, 20 mm)"): size + "-10", shape("rect(30 mm, 20 mm) - circle(d: 0)"): size + "0", shape("ellipse(40 mm, 0)"): size + "0",
    shape("rect(40 mm, 30 mm, corner: 16 mm)"): "s: this corner radius is too large: 15 mm is the most",
    shape("rect(40 mm, 30 mm, corner: 15 mm)"): None, shape("rect(40 mm, 30 mm, corner: [16 mm, 16 mm, 0, 0])"): None,
    shape("polygon([[0, 0], [40 mm, 0], [0, 30 mm]], corner: 11 mm)"): "s: this corner radius is too large at [40, 0]",
    shape("polygon([[0, 0], [40 mm, 30 mm], [40 mm, 0], [0, 20 mm]])"): "s: the outline crosses itself at [16, 12]",
    shape("ngon(2, d: 20 mm)"): "s: " + least(3, 2), shape("circle(d: 40 mm) - repeat(circle(d: 2 mm), at: ring(d: 20 mm, count: 2.5))"): "s: " + least(1, 2.5),
    "sketch s on xy { o = rect(40 mm, 30 mm) }\n b = extrude(s, -10 mm)": "b: the height must be more than 0, and this is -10",
    BOX + "f = fillet(edges(b.top, b.sides), 0)": "f: a size must be more than 0, and this is 0",
    BOX + "h = hole(face: b.top, at: [0, 0], d: 5 mm, counterbore_d: 3 mm, counterbore_depth: 2 mm)": "h: counterbore_d: must be larger than the hole",
    BOX + "r = spin(b, count: 1, about: z)": "r: " + least(2, 1),
    "sketch s on xy { o = rect(4 mm, 3 mm, center: [9 mm, 0]) }\n b = revolve(s, axis: y, angle: 400 deg)": "b: the angle goes up to 360 degrees and isn't 0, and this is 400",
}
def draw(text):
    with tempfile.TemporaryDirectory() as d:
        f = pathlib.Path(d) / "p.part.txt"; f.write_text('partdown 3\npart "Numbers" {\n ' + text + "\n}\n"); out = pathlib.Path(d) / "o.stl"
        r = subprocess.run(["node", str(here / "run.mjs"), str(f), str(out)], capture_output=True, text=True); o = r.stdout + r.stderr
        return re.findall(r'PARTDOWN ERROR ([^"\n]*)', o)[:1] or (None if out.exists() else o[-200:])
with ThreadPoolExecutor(os.cpu_count() or 2) as ex: got = list(ex.map(draw, CASES))
bad = 0
for (text, want), g in zip(CASES.items(), got):
    ok = g == (want and [want]); bad += not ok
    print(f"{'pass' if ok else 'FAIL'}  {want or 'drawn'}" + ("" if ok else f"\n  got  {g}\n  from {text}"))
print(f"{len(CASES) - bad} of {len(CASES)} pass"); sys.exit(bool(bad))
