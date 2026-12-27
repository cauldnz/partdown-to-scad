#!/usr/bin/env python3
"""Turn a 3D Builds part into a MakerWorld customiser: a slider for each size, and nothing to paste.

python3 src/partdown2scad.py bracket.part.txt bracket.scad --title "Shelf bracket" --by "Your name" --licence "CC BY 4.0" --check

The customiser is the reader with the part's text inside it and its sizes on sliders, so both draw with the same code.
The whole route, from a design in 3D Builds to a MakerWorld listing, is in docs/publish-a-customiser.md."""
import argparse, collections, fractions, os, pathlib, re, struct, subprocess, sys, tempfile, time

here = pathlib.Path(__file__).resolve().parent; repo = here.parent
MM = {"mm": 1, "cm": 10, "m": 1000, "inch": 25.4, "ft": 304.8}
DEG = {"deg": 1, "rad": 57.29577951308232}
UNIT = "|".join(sorted([*MM, *DEG], key=len, reverse=True))
NUM = r"[-+]?(?:\d+/\d+|\d*\.?\d+(?:e[-+]?\d+)?)"
PARAM = re.compile(rf"""\bparam\s+(?P<name>\w+)\s*(?::\s*(?P<kind>\w+))?\s*=\s*(?P<value>{NUM})[ \t]*(?P<unit>(?:{UNIT})\b)?
    (?:[ \t]*\bin\s+(?P<low>{NUM})[ \t]*(?P<low_unit>(?:{UNIT})\b)?[ \t]*\.\.[ \t]*(?P<high>{NUM})[ \t]*(?P<high_unit>(?:{UNIT})\b)?)?
    (?P<rest>[^"\n]*?)(?:"(?P<label>[^"\n]*)"|(?=\n|\bparam\b)|$)""", re.X)
Size = collections.namedtuple("Size", "name kind value unit low high label")


def number(s): return float(fractions.Fraction(s)) if "/" in s else float(s)
def g(x): return f"{x:.6g}"
def blank_comments(text):
    """Comments become spaces, so every position in the text stays the same."""
    return re.sub(r'"[^"\n]*"|//[^\n]*', lambda m: m[0] if m[0][0] == '"' else " " * len(m[0]), text)


def sizes_of(text):
    """Every `param` in the text. low and high are None when it has no range, or a unit the reader doesn't use."""
    out = []
    for m in PARAM.finditer(blank_comments(text)):
        unit, low, high = m["unit"] or "", m["low"], m["high"]
        known = not re.match(r"\s*[A-Za-z%]", m["rest"]) or re.match(r"\s*(sketch|let|\w+\s*=)", m["rest"])   # what follows a number is a new statement, not another unit
        if high is None or not known: low = high = None
        else:
            end = m["high_unit"] or m["low_unit"] or unit; start = m["low_unit"] or end; table = MM if unit in MM else DEG
            convert = lambda v, u: number(v) * (table[u] / table[unit] if u != unit and u in table and unit in table else 1)
            low, high = convert(low, start), convert(high, end)
            if high <= low: low = high = None
        out.append(Size(m["name"], m["kind"] or "", number(m["value"]), unit, low, high, m["label"] or ""))
    return out


def step(p):
    """The coarsest step that has at least 12 stops and lands on the part's own size."""
    if p.kind == "count": return 1
    for s in (1, 0.5, 0.25, 0.1, 0.05, 0.02, 0.01, 0.005, 0.002, 0.001):
        k = (p.value - p.low) / s
        if (p.high - p.low) / s >= 12 and abs(k - round(k)) < 1e-6: return s
    return 0.001


def unit_name(p):
    return {"mm": "mm", "deg": "degrees"}.get(p.unit, p.unit) or {"length": "mm", "angle": "degrees"}.get(p.kind, "")


def convert(text, title=None, by=None, licence=None, hide_notes=False, reader=here / "PartdownReader.scad"):
    """Returns the customiser's code, the sizes that got a slider, and the sizes that didn't."""
    text = text.replace("\r", ""); name = re.search(r'part\s+"([^"]+)"', text); every = sizes_of(text)
    sliders = [p for p in every if p.high is not None]; fixed = [p for p in every if p.high is None]
    credit = ". ".join(([f"(c) {by}"] if by else []) + ([f"Licence: {licence}"] if licence else []))
    head = [f"// {title or (name[1] if name else 'Part')}"] + ([f"// {credit}"] if credit else []) + [
        "// Designed in Claude's 3D Builds. The part's own text is near the end, and the code below draws it.",
        "// Drawing code: Partdown Reader (c) 2026 Chris Auld (Cauldnz), CC BY 4.0, https://github.com/cauldnz/partdown-to-scad", "",
        "use <BOSL2/std.scad>", "use <BOSL2/threading.scad>", "", "/* [Sizes] */"]
    for p in sliders:
        u = unit_name(p); help_text = f"{p.label} ({u})" if p.label and u else p.label or (f"in {u}" if u else "")   # MakerWorld shows the name, then this line
        head += [f"// {help_text}"] * bool(help_text) + [f"{p.name} = {g(p.value)}; // [{g(p.low)}:{g(step(p))}:{g(p.high)}]"]
    quoted = text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    sizes = ', ", ", '.join(f'"{p.name} = ", {p.name}, "{" " + p.unit if p.unit else ""}"' for p in sliders)
    code = pathlib.Path(reader).read_text(); mark = "/* [Hidden] */\n"; body = code[code.index(mark) + len(mark):]

    def swap(old, new):
        nonlocal body
        if body.count(old) != 1: sys.exit(f"The reader has changed: can't find `{old}` in it.")
        body = body.replace(old, new)
    # Whoever opens the customiser has sliders and no text, so the plate talks about sizes.
    swap("""lines = concat(["PARTDOWN READER CAN'T DRAW THIS PART", "", "Send a screenshot of this plate to your AI:", ""], ASK_ERR);""",
         """lines = ["THESE SIZES DON'T WORK TOGETHER", "", "Go back to the sizes it started with,", "then change one at a time."];""")
    if hide_notes: swap("if (len(WARN) > 0) warn_notes();", "")
    hidden = [mark.strip(), f'partdown = "{quoted}";', f"sizes = str({sizes});" if sliders else 'sizes = "";', 'rims = "smooth"; rim_step = 0.2; circle_sides = 128;']
    return "\n".join(head) + "\n\n" + "\n".join(hidden) + "\n" + body, sliders, fixed


def set_sizes(text, sizes):
    """The part's text with other sizes in it."""
    for m in reversed(list(PARAM.finditer(blank_comments(text)))):
        if m["name"] in sizes: text = text[:m.start("value")] + g(sizes[m["name"]]) + text[m.end("value"):]
    return text


def set_sliders(scad, sizes):
    for n, v in sizes.items(): scad = re.sub(rf"^{n} = [^;]+;", f"{n} = {g(v)};", scad, count=1, flags=re.M)
    return scad


def box(stl):
    """The size of an STL's box, in mm."""
    points = [t[k:k + 3] for t in struct.iter_unpack("<12fH", pathlib.Path(stl).read_bytes()[84:]) for k in (3, 6, 9)]
    return tuple(round(max(axis) - min(axis), 2) for axis in zip(*points))


def check(text, scad, sliders):
    """Draws the part at its own sizes and with each slider at both ends. With PD_KERNEL set, compares each with 3D Builds."""
    if not (repo / "test/node_modules").exists(): sys.exit("Run test/setup.sh once, then --check works.")
    kernel = bool(os.environ.get("PD_KERNEL"))
    if kernel:
        argv, sys.argv = sys.argv, ["scoreboard.py", "none"]; sys.path.insert(0, str(repo / "test"))
        import numpy as np, scoreboard as sb
        sys.argv = argv
    cases = [("the sizes it starts with", {})] + [(f"{p.name} = {g(v)}", {p.name: v}) for p in sliders for v in (p.low, p.high)]
    if len(sliders) > 1: cases += [(f"every slider at its {end}", {p.name: getattr(p, field) for p in sliders}) for end, field in (("lowest", "low"), ("highest", "high"))]
    count = collections.Counter(); slowest = 0
    for label, sizes in cases:
        tmp = pathlib.Path(tempfile.mkdtemp()); (tmp / "part.part.txt").write_text(set_sizes(text, sizes)); src = set_sliders(scad, sizes)
        ref, err = sb.kernel(str(tmp / "part.part.txt")) if kernel else (None, None)
        if err:
            why = re.search(r"ERROR \S+ (.*?)(?= ERROR | \d+ (?:body|bodies)|$)", err)
            kind = "NOT ONE PART" if not sizes else "NARROW THE RANGE" if len(sizes) == 1 else "CLASH"; count[kind] += 1
            print(f"  {kind}  {label}: 3D Builds can't build it. {why[1][:150] if why else err[:150]}", flush=True); continue
        # a thread may start anywhere round its rod, so a threaded part is right if one of ten starts matches
        turns = [None] + ([i / 10 + 0.03 for i in range(10)] if kernel and "thread(" in text else [])
        for turn in turns:
            (tmp / "c.scad").write_text(src if turn is None else src.replace("THREAD_TURN = undef;", f"THREAD_TURN = {turn};", 1)); t = time.time()
            r = subprocess.run(["node", str(repo / "test/run.mjs"), "-", str(tmp / "o.stl")], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(tmp / "c.scad")))
            if turn is None: seconds = time.time() - t; out = r.stdout + r.stderr
            plate = re.findall(r'PARTDOWN ERROR ([^"\n]*)', out); notes = re.findall(r'PARTDOWN WARNING ([^"\n]*)', out); good, how = True, ""
            if plate: good, how = False, "error plate: " + plate[0]
            elif not (tmp / "o.stl").exists(): good, how = False, "nothing drawn"
            elif kernel:
                v, w = sb.stl(tmp / "o.stl"), sb.stl(ref); a, b = sb.dist(sb.sample(v), w), sb.dist(sb.sample(w), v)
                off, most = max(a.max(), b.max()), max(np.percentile(a, 99), np.percentile(b, 99)); size = np.ptp(w.reshape(-1, 3), axis=0).max(); tol = max(0.1, 1e-4 * size)
                good, how = most <= 1.5 * tol and off <= 5 * tol, f"{off:.2f} mm from 3D Builds at most"
            else: how = "{} x {} x {} mm".format(*box(tmp / "o.stl"))
            if good or plate: break
        slowest = max(slowest, seconds); count["ok" if good else "bad"] += 1
        print(f"  {'ok  ' if good else 'BAD '}  {label}: {how}" + "".join(f"\n        note: {n[:150]}" for n in notes[:3]), flush=True)
    narrow = count["NARROW THE RANGE"]
    print(f"{count['ok']} of {len(cases)} " + ("match 3D Builds" if kernel else "draw") + (f", {narrow} need{'s' if narrow == 1 else ''} a narrower range" if narrow else "") + f". The slowest took {slowest:.0f} s.")
    return not (count["bad"] or narrow or count["NOT ONE PART"])


def main():
    p = argparse.ArgumentParser(description="Turn a 3D Builds part into a MakerWorld customiser with a slider for each size.", epilog="The whole route is in docs/publish-a-customiser.md.")
    p.add_argument("part", type=pathlib.Path, help="the part's text, a .part.txt file"); p.add_argument("out", type=pathlib.Path, help="the customiser to write, a .scad file")
    p.add_argument("--title", help="first line of the file (default: the part's name)"); p.add_argument("--by", help="your name, for the credit line"); p.add_argument("--licence", "--license", help='your licence, such as "CC BY 4.0"')
    p.add_argument("--check", action="store_true", help="draw it at both ends of every slider"); p.add_argument("--hide-notes", action="store_true", help="don't show a CHECK note beside the part, once you're happy with how it is drawn")
    p.add_argument("--reader", type=pathlib.Path, default=here / "PartdownReader.scad", help=argparse.SUPPRESS)
    a = p.parse_args(); text = a.part.read_text(); scad, sliders, fixed = convert(text, a.title, a.by, a.licence, a.hide_notes, a.reader); a.out.write_text(scad)
    print(f"{a.out}: {len(sliders)} slider{'' if len(sliders) == 1 else 's'}" + (": " + ", ".join(s.name for s in sliders) if sliders else ""))
    if fixed: print("No slider, because it has no range: " + ", ".join(s.name for s in fixed))
    if not (a.by and a.licence): print('Add --by "Your name" and --licence "..." before you publish.')
    if a.check: sys.exit(not check(text, scad, sliders))


if __name__ == "__main__": main()
