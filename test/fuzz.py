#!/usr/bin/env python3
"""Random small parts, each drawn by the reader and by 3D Builds, to find what the hand-written tests don't think of. Needs the kernel (docs/testing.md).

python3 test/fuzz.py [how many] [--seed 1] [--kind picks|named|copies|box]   prints every part that is drawn wrong without a note, and keeps its text in test/.cache/fuzz"""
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

def box(R):
    """A box, sometimes with a neck, hollowed, then perhaps split, given a lip, a post, a hole, a window or a rounded edge."""
    w, d, h, t = R.choice([40, 60]), R.choice([30, 40]), R.choice([20, 25]), R.choice([1.5, 2, 3]); L = []; P = R.choice(["rect", "rect", "bent", "round", "slant"]); c = R.choice([0, 0, 1, 4, 8]); down = R.choice(["", "", ", down: true"])
    o = {"rect": f"rect({mm(w)}, {mm(d)}, corner: {mm(c)})", "round": f"circle(d: {mm(d)})", "slant": f"polygon([[{mm(-w/2)}, {mm(-d/2)}], [{mm(w/2)}, {mm(-d/2)}], [{mm(w/2)}, 0], [{mm(w/4)}, {mm(d/2)}], [{mm(-w/2)}, {mm(d/2)}]], corner: {mm(min(c, 4))})",
         "bent": f"polygon([[{mm(-w/2)}, {mm(-d/2)}], [{mm(w/2)}, {mm(-d/2)}], [{mm(w/2)}, 0], [0, 0], [0, {mm(d/2)}], [{mm(-w/2)}, {mm(d/2)}]], corner: {mm(min(c, 4))})"}[P]
    plane = R.choice(["xy", "xy", "xz"]); L += [f"sketch p on {plane} {{ o = {o} }}", f"box = extrude(p, {mm(h)}{down})"]; top, bot = ("box.end", "box.start")
    neck = R.random() < .2 and not down
    if neck: L += [f"sketch q on {top} {{ o = {R.choice(['circle(d: %s, center: [%s, 0])' % (mm(R.choice([12, 18])), mm(R.choice([0, -8]))), 'rect(%s, 14 mm, center: [%s, 0])' % (mm(R.choice([14, 70])), mm(R.choice([0, -10])))])} }}", "neck = extrude(q, 8 mm)"]; top = "neck.end"
    soft = not neck and R.random() < .25
    if soft: L.append(f"early = {R.choice(['fillet', 'chamfer'])}(edges({R.choice([bot, bot, top])}, box.sides), {mm(R.choice([1, 2.5, 4]))})")
    sides = {"rect": [0, 1, 2, 3], "slant": [0, 1, 3, 4], "bent": [0, 1, 2, 3, 4, 5], "round": []}[P] if not neck and P != "rect" else []; F = R.choice([[top], [top], [bot], [top, bot], []])
    if P == "rect" and not neck and plane == "xy" and R.random() < .4: F = F[:1] * R.choice([0, 1]) + R.sample(["box.left", "box.right", "box.front", "box.back"], R.choice([1, 1, 2]))
    if sides and R.random() < .4: F = F[:1] * R.choice([0, 1]) + [f"box.side(o.edge[{e}])" for e in R.sample(sides, R.choice([1, 1, 2]))]
    ends = [e for e in (top, bot) if e not in F]; ex = f", except: [[{ends[0]}, {mm(t + 2)}]]" if ends and R.random() < .2 else ""
    L.append(f"hollow = shell({'open: ' + ' + '.join(F) + ', ' if F else ''}wall: {t} mm{ex}{', inside: round' if R.random() < .1 else ''})")
    seam = None
    for k in R.sample(["split", "lip", "lip", "post", "hole", "window", "round"], R.choice([0, 1, 2, 3])):
        if k == "split": L.append(f"seam = split(by: {R.choice([plane + '(%s)' % mm(-h * .6 if down else h * .6), 'yz(%s)' % mm(R.choice([0, 5]))])}, half: {R.choice([0, 1])})"); seam = "seam.floor"
        elif k == "lip" and not any(x.startswith("rim") for x in L): L.append(f"rim = lip({seam or top}, along: {R.choice(['hollow', 'hollow', 'box.sides'])}, width: {R.choice([.8, 1, 1.6])} mm, height: {R.choice([2, 1.5, -2])} mm)")
        elif k == "post": L += [f"sketch s on hollow.floor {{ o = circle(d: 7 mm, center: [{mm(R.choice([-8, -10]))}, {mm(R.choice([-6, 0]))}]) }}", f"post = extrude(s, {mm(R.choice([8, 12]))})"]
        elif k == "hole": L.append(f"drain = hole({R.choice([bot, bot, 'hollow.floor'])}, at: [{mm(-6)}, {mm(-5)}], d: 4 mm)")
        elif k == "window": L += [f"sketch v on {'xz' if plane == 'xy' else 'xy'} {{ o = rect(8 mm, 6 mm, center: [-6 mm, {mm((-1 if down else 1) * (h / 2 if plane == 'xy' else h / 2))}]) }}", "win = cut(v, both: true)"]
        elif k == "round": L.append(f"late = {R.choice(['fillet', 'chamfer'])}(edges({R.choice([top + ', box.sides', top + ', hollow.walls', bot + ', box.sides', 'hollow.floor, hollow.walls'])}), {R.choice([.5, 1])} mm)")
    return 'partdown 3\npart "Random box" {\n  material "PETG"\n  ' + "\n  ".join(L) + "\n}\n"

def run(i):
    k = kind or random.Random(i * 7 + 1).choice(["picks", "picks", "named", "copies", "box", "box"]); f = OUT / f"{k}_{i}.part.txt"; f.write_text(box(random.Random(i)) if k == "box" else part(random.Random(i), k)); return i, k, sb.one_at(("fuzz", str(f)), sb.reader)
if __name__ == "__main__":
    from concurrent.futures import ThreadPoolExecutor
    c = collections.Counter()
    with ThreadPoolExecutor(int(opt("--jobs", 2))) as ex:
        for i, k, r in ex.map(run, range(seed * 10000, seed * 10000 + count)):
            c[r[2]] += 1
            if r[2] in ("wrong", "blank"): print(f"{r[2]:6s} {k}_{i}  {r[3][:120]}", flush=True)
            else: (OUT / f"{k}_{i}.part.txt").unlink()
    print(dict(c), "(n/a: 3D Builds can't build it)")
