#!/usr/bin/env python3
"""Random small parts, each drawn by the reader and by 3D Builds, to find what the hand-written tests don't think of. Needs the kernel (docs/testing.md).

python3 test/fuzz.py [how many] [--seed 1] [--kind picks|named|copies]   prints every part that is drawn wrong without a note, and keeps its text in test/.cache/fuzz"""
import sys, random, pathlib, collections, os
import importlib
here = pathlib.Path(__file__).resolve().parent; a = sys.argv[1:]; opt = lambda k, d: a[a.index(k) + 1] if k in a else d
count = int(a[0]) if a and a[0].isdigit() else 50; seed = int(opt("--seed", 1)); kind = opt("--kind", "")
sys.argv = ["scoreboard.py", "repo", "--name", f"fuzz{seed}"]; sys.path.insert(0, str(here)); sb = importlib.import_module("scoreboard")
OUT = here / ".cache/fuzz"; OUT.mkdir(parents=True, exist_ok=True)
mm = lambda v: f"{round(v * 2) / 2:g} mm"

def part(R, kind):
    """A plate, then up to three slots, holes, pockets, tabs or flush neighbours, then one or two roundings, then perhaps a copy."""
    w, d, h = R.choice([40, 50, 60]), R.choice([24, 30, 40]), R.choice([6, 8, 10]); L = []
    c = [R.choice([0, 0, 4, 7, 10]) for _ in range(4)] if R.random() < .6 else [R.choice([0, 5, 8])] * 4
    hole = R.random() < .3; shape = f"polygon([[{mm(-w/2)}, {mm(-d/2)}], [{mm(w/2)}, {mm(-d/2)}], [{mm(w/2)}, {mm(d/2)}], [{mm(-w/2)}, {mm(d/2)}]], corner: [{', '.join(mm(x) for x in c)}])"
    L += [f"sketch p on xy {{ o = {shape}{' - circle(d: 9 mm, center: [6 mm, 2 mm])' if hole else ''} }}", f"plate = extrude(p, {mm(h)})"]; feats = ["plate"]; made = []
    for i in range(R.choice([0, 1, 1, 2, 3])):
        t = R.choice(["slot", "slot", "bite", "pocket", "tab", "flush", "low", "hole", "side"]); x, y = R.uniform(-w/2, w/2), R.uniform(-d/2, d/2); s, f = f"s{i}", f"f{i}"
        if t == "slot": L += [f"sketch {s} on xy({mm(h)}) {{ o = rect({mm(R.choice([3, 6, 8]))}, {mm(90)}, center: [{mm(x*.8)}, 0]{', turn: %d deg' % R.choice([0, 0, 90, 25])}) }}", f"{f} = cut({s}, depth: {mm(R.choice([2.5, 4]))})"]
        elif t == "bite": L += [f"sketch {s} on xy({mm(h)}) {{ o = circle(d: {mm(R.choice([6, 10]))}, center: [{mm(x)}, {mm(R.choice([-d/2, d/2]))}]) }}", f"{f} = cut({s})"]
        elif t == "pocket": L += [f"sketch {s} on xy({mm(h)}) {{ o = rect({mm(16)}, {mm(10)}, center: [{mm(x*.4)}, {mm(y*.3)}], corner: {mm(R.choice([0, 2, 4]))}) }}", f"{f} = cut({s}, depth: 3 mm)"]
        elif t == "tab": L += [f"sketch {s} on xy {{ o = rect({mm(10)}, {mm(R.choice([4, 8]))}, center: [{mm(x*.7)}, {mm(y)}]) }}", f"{f} = extrude({s}, {mm(h + 8)})"]
        elif t == "flush": L += [f"sketch {s} on xy {{ o = {R.choice(['rect(%s, %s, center: [%s, %s])' % (mm(20), mm(R.choice([12, d])), mm(R.choice([-w/2, w/2])), mm(R.choice([0, 0, 4]))), 'circle(d: %s, center: [%s, 0])' % (mm(R.choice([d, d*.7])), mm(R.choice([-w/2, w/2])))])} }}", f"{f} = extrude({s}, {mm(h)})"]
        elif t == "low": L += [f"sketch {s} on xy {{ o = rect({mm(18)}, {mm(12)}, center: [{mm(R.choice([-w/2, w/2]))}, {mm(y*.6)}], corner: {mm(R.choice([0, 3]))}) }}", f"{f} = extrude({s}, {mm(h - 3)})"]
        elif t == "hole": L += [f"{f} = hole(plate.top, at: [{mm(x*.6)}, {mm(y*.5)}], d: {mm(R.choice([4, 6]))})"]
        else: L += [f"sketch {s} on xz {{ o = rect({mm(6)}, {mm(R.choice([4, 2*h]))}, center: [{mm(x*.8)}, {mm(R.choice([0, h]))}]) }}", f"{f} = cut({s}, both: true)" if R.random() < .5 else f"{f} = cut({s})"]
        feats.append(f); made.append((t, f))
    def pick():
        k = R.random(); z = mm(h) if R.random() < .75 else "0"
        if k < .3: q = (R.choice([-w/2, w/2]), R.uniform(-d/2 + 10.5, d/2 - 10.5) if d > 24 else 0)
        elif k < .75: q = (R.uniform(-w/2 + 10.5, w/2 - 10.5), R.choice([-d/2, d/2]))
        elif hole: q = (6 + 4.5, 2)
        else: q = (R.choice([-w/2, w/2]), 0)
        return f"edges(near: [{q[0]:.2f} mm, {q[1]:.2f} mm, {z}])"
    n = R.choice([1, 1, 2, 3]); r = R.choice([1, 1.5, 2]); op = R.choice(["fillet", "fillet", "chamfer"])
    if kind == "named":
        for i in range(R.choice([1, 2])):
            e = R.choice(["edges(plate.top, plate.sides)", "edges(plate.bottom, plate.sides)", "edges(plate.top + plate.bottom, plate.sides)", "edges(plate.sides, vertical)", "edges(plate.top, plate.right)"] + [f"edges(plate.top, {f}.walls)" for t, f in made if t in ("pocket", "slot", "bite")] + [f"edges({f}.sides, plate.top, concave)" for t, f in made if t == "tab"] + [f"edges({f}.top, {f}.sides)" for t, f in made if t in ("tab", "low")])
            L.append(f"r{i} = {R.choice(['fillet', 'chamfer'])}({e}, {mm(R.choice([1, 1.5]))})")
    elif R.random() < .5 or n == 1: L.append(f"r0 = {op}({' + '.join(pick() for _ in range(n))}, {mm(r)})")
    else: L += [f"r{i} = {op}({pick()}, {mm(r)})" for i in range(n)]
    if kind == "copies" or R.random() < .15:
        f = R.choice(feats); extra = R.choice(["", " + r0"]); L.append(R.choice([f"copy = mirror({f}{extra}, across: yz({mm(w/2 + 8)}))", f"copy = repeat({f}{extra}, count: 2, by: [{mm(w*.8)}, 0, 0])"]))
    return 'partdown 3\npart "Random" {\n  material "PETG"\n  ' + "\n  ".join(L) + "\n}\n"

def run(i):
    k = kind or random.Random(i * 7 + 1).choice(["picks", "picks", "named", "copies"]); f = OUT / f"{k}_{i}.part.txt"; f.write_text(part(random.Random(i), k)); return i, k, sb.one_at(("fuzz", str(f)), sb.reader)
if __name__ == "__main__":
    from concurrent.futures import ThreadPoolExecutor
    c = collections.Counter()
    with ThreadPoolExecutor(int(opt("--jobs", 2))) as ex:
        for i, k, r in ex.map(run, range(seed * 10000, seed * 10000 + count)):
            c[r[2]] += 1
            if r[2] in ("wrong", "blank"): print(f"{r[2]:6s} {k}_{i}  {r[3][:120]}", flush=True)
            else: (OUT / f"{k}_{i}.part.txt").unlink()
    print(dict(c), "(n/a: 3D Builds can't build it)")
