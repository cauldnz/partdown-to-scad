#!/usr/bin/env python3
"""Turn a 3D Builds part into an ordinary MakerWorld customiser: one slider per `param`, nothing to paste.

python3 src/partdown2scad.py part.part.txt out.scad [--title "Cup holder"] [--by "Your name"] [--licence "CC BY 4.0"] [--reader x.scad] [--check]

The published file is the reader itself with the part's text inside it and its sizes on sliders, so the two uses share every line of
the reading and drawing code. --check draws the part at its own sizes and with each slider at both ends, and compares each with the
3D Builds kernel (same rule as test/scoreboard.py): a slider that draws wrong or not at all is caught before anything is posted."""
import re, sys, pathlib, subprocess, os, tempfile, hashlib
here = pathlib.Path(__file__).resolve().parent
PARAM = re.compile(r'^\s*param\s+(\w+)\s*(?::\s*(\w+))?\s*=\s*(-?[\d.]+)\s*(mm|deg|cm|m|in(?=\s+in\b))?\s*(?:in\s+(-?[\d.]+)\s*(?:mm|deg|cm|m)?\s*\.\.\s*(-?[\d.]+)\s*(mm|deg|cm|m)?)?\s*(?:"([^"]*)")?', re.M)
def params(text):
    out = []
    for m in PARAM.finditer(text):
        n, typ, v, u, lo, hi, _, label = m.groups(); out.append(dict(name=n, type=typ or "", value=float(v), unit=u or "", lo=None if lo is None else float(lo), hi=None if hi is None else float(hi), label=label or n.replace("_", " ").capitalize()))
    return out
def g(x): return f"{x:.6g}"
def step(p):
    if p["type"] == "count": return 1
    r = p["hi"] - p["lo"]
    for s in (1, 0.5, 0.25, 0.1, 0.05, 0.02, 0.01):   # the coarsest step that has at least 12 stops and lands on the part's own size
        k = (p["value"] - p["lo"]) / s
        if r / s >= 12 and abs(k - round(k)) < 1e-6: return s
    return 0.01
def bake(text, reader, title, licence, by):
    P = [p for p in params(text) if p["lo"] is not None and p["hi"] > p["lo"]]; esc = text.replace("\r", "").replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    head = [f"// {title}", f"// {by}Licence: {licence}", "// Designed in Claude's 3D Builds. The part's own text is near the end, and the code below draws it.", "// Drawing code: Partdown Reader (c) 2026 Chris Auld (Cauldnz), CC BY 4.0, https://github.com/cauldnz/partdown-to-scad", "", "use <BOSL2/std.scad>", "use <BOSL2/threading.scad>", "", "/* [Sizes] */"]
    for p in P: head += [f"// {p['label']}" + (" (mm)" if p["type"] == "length" or p["unit"] == "mm" else " (degrees)" if p["type"] == "angle" or p["unit"] == "deg" else ""), f"{p['name']} = {g(p['value'])}; // [{g(p['lo'])}:{g(step(p))}:{g(p['hi'])}]"]
    i = reader.index("/* [Hidden] */"); body = reader[i:]
    sizes = ", \", \", ".join(f"\"{p['name']} = \", {p['name']}, \"{(' ' + p['unit']) if p['unit'] else ''}\"" for p in P)
    hid = ['/* [Hidden] */', f'partdown = "{esc}";', f"sizes = str({sizes});" if P else 'sizes = "";', 'rims = "smooth"; rim_step = 0.2; circle_sides = 128;']
    return "\n".join(head) + "\n\n" + "\n".join(hid) + "\n" + body[len("/* [Hidden] */\n"):], P
def setparam(text, n, v): return re.sub(rf'^(\s*param\s+{n}\s*(?::\s*\w+)?\s*=\s*)-?[\d.]+', lambda m: m[1] + g(v), text, count=1, flags=re.M)
if __name__ == "__main__":
    a = sys.argv[1:]; opt = lambda k, d: a[a.index(k) + 1] if k in a else d
    src, out = pathlib.Path(a[0]), pathlib.Path(a[1]); text = src.read_text(); m = re.search(r'part\s+"([^"]+)"', text)
    reader = pathlib.Path(opt("--reader", here / "PartdownReader.scad")).read_text()
    scad, P = bake(text, reader, opt("--title", m[1] if m else src.stem), opt("--licence", "not chosen yet"), "(c) " + opt("--by", "") + ". " if opt("--by", "") else ""); out.write_text(scad)
    print(f"{out}: {len(P)} sliders, {len(scad)//1024} KB: " + ", ".join(p["name"] for p in P))
    if "--check" in a:
        sys.argv = ["scoreboard.py", "none", "--name", "bake", "--only", "\0"]; sys.path.insert(0, str(here.parent / "test"))
        import scoreboard as sb
        import numpy as np
        cases = [("as designed", {})] + [(f"{p['name']} = {g(v)}", {p["name"]: v}) for p in P for v in (p["lo"], p["hi"])]; bad = na = 0
        for lab, ch in cases:
            t = text; s = scad
            for n, v in ch.items(): t = setparam(t, n, v); s = re.sub(rf"^{n} = [^;]+;", f"{n} = {g(v)};", s, count=1, flags=re.M)
            d = pathlib.Path(tempfile.mkdtemp()); (d / "k.part.txt").write_text(t); (d / "s.scad").write_text(s)
            ref, err = sb.kernel(str(d / "k.part.txt"))
            r = subprocess.run(["node", str(here.parent / "test/run.mjs"), "-", str(d / "o.stl")], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(d / "s.scad"))); o = r.stdout + r.stderr
            if err: na += 1; print(f"  n/a    {lab}: 3D Builds can't build this size either ({err[:90]})"); continue
            er = re.findall(r'PARTDOWN (?:ERROR|WARNING) ([^"\n]*)', o)
            if not (d / "o.stl").exists(): print(f"  BLANK  {lab}: {o[-160:]}"); bad += 1; continue
            v, w = sb.stl(d / "o.stl"), sb.stl(ref); d1, d2 = sb.dist(sb.sample(v), w), sb.dist(sb.sample(w), v); p99, mx = max(np.percentile(d1, 99), np.percentile(d2, 99)), max(d1.max(), d2.max()); ok = p99 <= .15 and mx <= .5
            bad += not ok; print(f"  {'right ' if ok else 'WRONG '} {lab}: furthest off {mx:.2f} mm" + (f" | {er[0][:90]}" if er else ""))
        print("nothing could be checked" if na == len(cases) else f"{len(cases) - na - bad} of {len(cases) - na} right" + (f", {na} that 3D Builds can't build" if na else "")); sys.exit(bad > 0)
