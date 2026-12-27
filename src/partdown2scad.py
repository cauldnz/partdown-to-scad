#!/usr/bin/env python3
"""Turn a 3D Builds part into a MakerWorld customiser: a slider or a dropdown for each parameter, and nothing to paste.

python3 src/partdown2scad.py bracket.part.txt bracket.scad --title "Shelf bracket" --by "Your name" --licence "CC BY 4.0" --check
python3 src/partdown2scad.py plate.part.txt+words.part.txt stand.part.txt sign.scad      two parts in two colours, and a dropdown for the third

The customiser is the reader with the part's text inside it and its parameters as sliders and dropdowns, so both draw with the same code.
The whole route, from a design in 3D Builds to a MakerWorld listing, is in docs/publish-a-customiser.md."""
import argparse, collections, fractions, itertools, os, pathlib, re, struct, subprocess, sys, tempfile, time

here = pathlib.Path(__file__).resolve().parent; repo = here.parent
MM = {"mm": 1, "cm": 10, "m": 1000, "inch": 25.4, "ft": 304.8}
DEG = {"deg": 1, "rad": 57.29577951308232}
UNIT = "|".join(sorted([*MM, *DEG], key=len, reverse=True))
NUM = r"[-+]?(?:\d+/\d+|\d*\.?\d+(?:e[-+]?\d+)?)"
PARAM = re.compile(rf"""\bparam\s+(?P<name>\w+)\s*(?::\s*(?P<kind>\w+))?\s*=\s*(?P<value>{NUM})[ \t]*(?P<unit>(?:{UNIT})\b)?
    (?:[ \t]*\bin\s+(?P<low>{NUM})[ \t]*(?P<low_unit>(?:{UNIT})\b)?[ \t]*\.\.[ \t]*(?P<high>{NUM})[ \t]*(?P<high_unit>(?:{UNIT})\b)?)?
    (?P<rest>[^"\n]*?)(?:"(?P<label>[^"\n]*)"|(?=\n|\bparam\b)|$)""", re.X)
Param = collections.namedtuple("Param", "name kind value unit low high label choices")


def number(s): return float(fractions.Fraction(s)) if "/" in s else float(s)
def g(x): return f"{x:.6g}"
def blank_comments(text):
    """Comments become spaces, so every position in the text stays the same."""
    return re.sub(r'"[^"\n]*"|//[^\n]*', lambda m: m[0] if m[0][0] == '"' else " " * len(m[0]), text)


def choices_of(label, low, high):
    """'Peg shape: 0 round, 1 six-sided' is a choice: every whole number in the range has a name. Returns the help text and the names."""
    m = re.fullmatch(r"\s*(?:([^:]*?)\s*:)?\s*(-?\d+\s+[^,:]+(?:,\s*-?\d+\s+[^,:]+)+)", label)
    named = {int(n): name.strip() for n, name in re.findall(r"(-?\d+)\s+([^,]+)", m[2])} if m else {}
    if low is None or not named or sorted(named) != list(range(int(low), int(high) + 1)) or re.search(r"[\[\]]", m[2]): return label, None
    return m[1] or "", named


def params_of(text):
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
        label, choices = choices_of(m["label"] or "", low, high) if m["kind"] == "count" else (m["label"] or "", None)
        out.append(Param(m["name"], m["kind"] or "", number(m["value"]), unit, low, high, label, choices))
    return out


def step(p):
    """The coarsest step that has at least 12 stops and lands on the part's own value."""
    if p.kind == "count": return 1
    for s in (1, 0.5, 0.25, 0.1, 0.05, 0.02, 0.01, 0.005, 0.002, 0.001):
        k = (p.value - p.low) / s
        if (p.high - p.low) / s >= 12 and abs(k - round(k)) < 1e-6: return s
    return 0.001


def unit_name(p):
    return {"mm": "mm", "deg": "degrees"}.get(p.unit, p.unit) or {"length": "mm", "angle": "degrees"}.get(p.kind, "")


def version_of(reader=here / "PartdownReader.scad"):
    return re.search(r'^READER_VERSION = "([^"]+)";', pathlib.Path(reader).read_text(), re.M)[1]


def setting(name, reader=here / "PartdownReader.scad"):
    """The name of a parameter's setting. The drawing code has names of its own, such as N and show, and those get a _ behind them."""
    own = {"partdown", "parameters", "rims", "rim_step", "circle_sides", "show", "notes", "PI", "undef", "true", "false", "let", "for", "each", "if", "else", "module", "function", "use", "include", "assert", "echo"}
    return name + "_" if name in own or re.search(rf"^{name} = ", pathlib.Path(reader).read_text(), re.M) else name


Words = collections.namedtuple("Words", "name words label widest")


def quoted_words(words, text): return re.search(r'\btext\s*\(\s*(?:words\s*:\s*)?"' + re.escape(words) + '"', blank_comments(text))


def words_of(option, text):
    """'name=HELLO:Your name:length - 20' opens up the words HELLO: the setting's name, the words, its help text and how wide they may be.
    The width is a number of mm, or a sum with the part's parameters in it."""
    m = re.fullmatch(r"(\w+)=([^:]+)(?::([^:]*))?(?::([^:]*?)(?:\s*mm)?\s*)?", option)
    if not m: sys.exit(f"Can't read --text {option!r}. Write it as name=WORDS:Help text, or name=WORDS:Help text:60 to keep the words within 60 mm.")
    if not quoted_words(m[2], text): sys.exit(f'There is no text("{m[2]}", ...) in this part.')
    widest = (m[4] or "0").strip(); known = {p.name for p in params_of(text) if p.high is not None}
    if not re.fullmatch(r"[\w\s.+\-*/()]+", widest) or not set(re.findall(r"[A-Za-z_]\w*", widest)) <= known: sys.exit(f"Can't work out the width {widest!r}. Use numbers and the names of parameters that have a range, such as 60 or length - 20.")
    return Words(m[1], m[2], (m[3] or "").strip(), widest)


def quote(s): return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def settings_of(sliders, words, reader):
    """The lines that MakerWorld turns into sliders, dropdowns and text boxes."""
    out = []
    for p in sliders:
        # MakerWorld shows the name, then this line, so a label that only repeats the name is left out
        u = unit_name(p); label = "" if p.label.lower() == p.name.replace("_", " ") else p.label
        help_text = f"{label} ({u})" if label and u else label or (f"in {u}" if u else "")
        out += [f"// {help_text}"] * bool(help_text) + [f"{setting(p.name, reader)} = {g(p.value)}; // [" + (", ".join(f"{n}:{name[:1].upper() + name[1:]}" for n, name in sorted(p.choices.items())) if p.choices else f"{g(p.low)}:{g(step(p))}:{g(p.high)}") + "]"]
    for w in words: out += [f"// {w.label}"] * bool(w.label) + [f"{setting(w.name, reader)} = {quote(w.words)};"]
    return out


def typed_in(sliders, reader):
    """The settings as the reader's `parameters` text."""
    return "str(" + ', ", ", '.join(f'"{p.name} = ", {setting(p.name, reader)}, "{" " + p.unit if p.unit else ""}"' for p in sliders) + ")" if sliders else '""'


def retyped(words, reader):
    return "[" + ", ".join(f"[{quote(w.words)}, {setting(w.name, reader)}, {re.sub(r'[A-Za-z_]\w*', lambda n: setting(n[0], reader), w.widest)}]" for w in words) + "]"


def head_of(title, by, licence, reader):
    credit = ". ".join(([f"(c) {by}"] if by else []) + ([f"Licence: {licence}"] if licence else []))
    return [f"// {title}"] + ([f"// {credit}"] if credit else []) + [
        "// Designed in Claude's 3D Builds. The part's own text is near the end, and the code below draws it.",
        f"// Drawing code: Partdown Reader {version_of(reader)} (c) 2026 Chris Auld (Cauldnz), CC BY 4.0, https://github.com/cauldnz/partdown-to-scad", "",
        "use <BOSL2/std.scad>", "use <BOSL2/threading.scad>", "", "/* [Parameters] */"]


def body_of(reader, *swaps):
    """The reader's own code after its settings, with these changes."""
    code = pathlib.Path(reader).read_text(); mark = "/* [Hidden] */\n"; body = code[code.index(mark) + len(mark):]
    # Whoever opens the customiser has sliders and no text, so the plate talks about those.
    for old, new in [("""lines = concat(["PARTDOWN READER CAN'T DRAW THIS PART", "", "Send a screenshot of this plate to your AI:", ""], ASK_ERR, ["", str("Partdown Reader ", READER_VERSION)]);""",
                      """lines = concat(["THESE SETTINGS DON'T WORK TOGETHER", ""], [for (e = NUMERR) each wrap1(e, 46)], len(NUMERR) > 0 ? [""] : [], ["Go back to the ones it started with,", "then change one at a time."]);"""), *swaps]:
        if body.count(old) != 1: sys.exit(f"The reader has changed: can't find `{old}` in it.")
        body = body.replace(old, new)
    return body


def name_of(text): m = re.search(r'part\s+"([^"]+)"', text); return m[1] if m else "Part"


def convert(text, title=None, by=None, licence=None, hide_notes=False, reader=here / "PartdownReader.scad", words=()):
    """Returns the customiser's code, the parameters that people can change, and the ones that stay fixed.
    words: what words_of() makes, for lettering that people type themselves."""
    text = text.replace("\r", ""); every = params_of(text); sliders = [p for p in every if p.high is not None]
    body = body_of(reader, *([("if (len(WARN) > 0) warn_notes();", "")] if hide_notes else []), *([("typed = [];", f"typed = {retyped(words, reader)};")] if words else []))
    hidden = ["/* [Hidden] */", f"partdown = {quote(text)};", f"parameters = {typed_in(sliders, reader)};", 'rims = "smooth"; rim_step = 0.2; circle_sides = 128;']
    return "\n".join(head_of(title or name_of(text), by, licence, reader) + settings_of(sliders, words, reader)) + "\n\n" + "\n".join(hidden) + "\n" + body, sliders, [p for p in every if p.high is None]


def shared(texts):
    """The parameters of several parts. One name is one setting, so it must start at the same value everywhere. Its range is what they all allow."""
    out = {}
    for text in texts:
        for p in params_of(text):
            q = out.get(p.name)
            if q is None: out[p.name] = p; continue
            if (q.value, q.unit) != (p.value, p.unit): sys.exit(f"{p.name} is {g(q.value)} {q.unit} in one part and {g(p.value)} {p.unit} in {name_of(text)}. A parameter that two parts share has to be the same in both.")
            low, high = (max(q.low, p.low), min(q.high, p.high)) if None not in (p.high, q.high) else (None, None)
            out[p.name] = q._replace(low=low, high=high, label=q.label or p.label, choices=q.choices if q.choices == p.choices else None)
    return list(out.values())


def convert_several(groups, title=None, by=None, licence=None, hide_notes=False, reader=here / "PartdownReader.scad", words=()):
    """Several parts in one customiser, each in its own colour. groups: [[text, text], [text]]: the parts in a group are drawn together, in place.
    With more than one group, a dropdown picks which to draw, and only that one is worked out."""
    groups = [[t.replace("\r", "") for t in group] for group in groups]; texts = [t for group in groups for t in group]; every = shared(texts)
    sliders = [p for p in every if p.high is not None]; fixed = [p for p in every if p.high is None]; which = "piece" if "piece" not in [p.name for p in every] + [w.name for w in words] else "which_piece"
    names = [re.sub(r"[\[\],:]", " ", name_of(group[0])).strip() for group in groups]
    if len(groups) > 1: sliders = [Param(which, "count", 0, "", 0, len(groups) - 1, "Which piece to print", dict(enumerate(names)))] + sliders
    body = body_of(reader, ('show = "";', ""), ("typed = [];", "")); body = body[:body.index("module mw_plate_1()")]
    top = re.search(r"^\$transform = .*$", body, re.M)[0]   # what BOSL2 looks for has to be set for the whole file
    draw = []
    for i, group in enumerate(groups):
        calls = [f"one_part({quote(t)}, {typed_in([p for p in sliders if p.name in {q.name for q in params_of(t)}], reader)}, {retyped([w for w in words if quoted_words(w.words, t)], reader)}, notes);" for t in group]
        draw += [(f"  if ({which} == {i}) {{" if len(groups) > 1 else "  {")] + ["    " + c for c in calls] + ["  }"]
    tail = ["  if (len(ERR) > 0) error_plate();", "  else { part(); " + ("" if hide_notes else "if (notes && len(WARN) > 0) warn_notes(); ") + "}", "}",
            "module pieces(notes) {", *draw, "}", "module mw_plate_1() pieces(false);", "module mw_assembly_view() pieces(true);", 'if (show == "part") mw_plate_1();', 'else if (show == "view") mw_assembly_view();', ""]
    return "\n".join(head_of(title or name_of(texts[0]), by, licence, reader) + settings_of(sliders, words, reader)) + "\n\n" + "\n".join(
        ["/* [Hidden] */", 'show = "";', top, 'module one_part(partdown, parameters, typed, notes, rims = "smooth", rim_step = 0.2, circle_sides = 128) {']) + "\n" + body + "\n".join(tail), sliders, fixed


def set_params(text, values):
    """The part's text with other values in it. A value for lettering is (the words in the part, the new words)."""
    for old, new in (v for v in values.values() if isinstance(v, tuple)): text = re.sub(r'(\btext\s*\(\s*(?:words\s*:\s*)?)"' + re.escape(old) + '"', lambda m: m[1] + f'"{new}"', text)
    for m in reversed(list(PARAM.finditer(blank_comments(text)))):
        if m["name"] in values: text = text[:m.start("value")] + g(values[m["name"]]) + text[m.end("value"):]
    return text


def set_sliders(scad, values):
    for n, v in ((setting(n), v) for n, v in values.items()):
        new = f"{n} = {quote(v[1]) if isinstance(v, tuple) else g(v)};"; scad = re.sub(rf'^{n} = (?:"(?:[^"\\\\]|\\\\.)*"|[^;"]+);', lambda m: new, scad, count=1, flags=re.M)
    return scad


def box(stl):
    """The size of an STL's box, in mm."""
    points = [t[k:k + 3] for t in struct.iter_unpack("<12fH", pathlib.Path(stl).read_bytes()[84:]) for k in (3, 6, 9)]
    return tuple(round(max(axis) - min(axis), 2) for axis in zip(*points))


LONG = "WILHELMINA MARGARETHA"   # 21 letters, about as wide as names get


def check_cases(sliders, words=()):
    """Defaults, each end or choice, and pairs of slider ends, then all ends together, then one letter, a long name and nothing for lettering."""
    cases = [("as it starts", {})] + [(f"{p.name} = {g(v)}", {p.name: v}) for p in sliders for v in (sorted(p.choices) if p.choices else (p.low, p.high))]
    # Two ends can clash even when each works on its own. Don't draw a pair again
    # if one end is already the default, or both ends were tested together before.
    defaults = {p.name: p.value for p in sliders}
    key = lambda values: tuple(sorted((n, v) for n, v in values.items() if v != defaults[n]))
    seen = {key(values) for _, values in cases}
    together = [(f"every slider at its {end}", {p.name: getattr(p, field) for p in sliders}) for end, field in (("lowest", "low"), ("highest", "high"))] if len(sliders) > 1 else []
    seen.update(key(values) for _, values in together)
    for p, q in itertools.combinations(sliders, 2):
        for a, b in itertools.product((p.low, p.high), (q.low, q.high)):
            values = {p.name: a, q.name: b}
            if key(values) in seen: continue
            seen.add(key(values))
            cases.append((f"{p.name} = {g(a)}, {q.name} = {g(b)}", values))
    return cases + together + [(f'{w.name} = "{v}"', {w.name: (w.words, v)}) for w in words for v in ("I", LONG, "")] + (
        [(f'every slider at its lowest, {w.name} = "{LONG}"', {**together[0][1], w.name: (w.words, LONG)}) for w in words] if together else [])


def render_problem(output):
    """OpenSCAD can report an error and still write an STL and return zero."""
    m = re.search(r"^ERROR:[ \t]*(.*)$", output, re.M)
    return (m[1].strip() or "unspecified error") if m else None


def check(text, scad, sliders, words=()):
    """Draws the check cases. With PD_KERNEL set, compares each with 3D Builds."""
    if not (repo / "test/node_modules").exists(): sys.exit("Run test/setup.sh once, then --check works.")
    kernel = bool(os.environ.get("PD_KERNEL"))
    if kernel:
        argv, sys.argv = sys.argv, ["scoreboard.py", "none"]; sys.path.insert(0, str(repo / "test"))
        try: import numpy as np, igl, scoreboard as sb
        except ModuleNotFoundError: sys.exit("Comparing with 3D Builds needs two more packages. Run: pip install numpy libigl")
        sys.argv = argv
    cases = check_cases(sliders, words)
    widest = {w.name: w.widest for w in words}
    count = collections.Counter(); slowest = 0
    for label, values in cases:
        # 3D Builds has no empty lettering, and doesn't make long words smaller
        kernel = bool(os.environ.get("PD_KERNEL")) and not any(isinstance(v, tuple) and (not v[1] or widest[n] != "0") for n, v in values.items())
        tmp = pathlib.Path(tempfile.mkdtemp()); (tmp / "part.part.txt").write_text(set_params(text, values)); src = set_sliders(scad, values)
        ref, err = sb.kernel(str(tmp / "part.part.txt")) if kernel else (None, None)
        if err:
            why = re.search(r"ERROR \S+ (.*?)(?= ERROR | \d+ (?:body|bodies)|$)", err)
            kind = "CAN'T BUILD" if not values else "NARROW THE RANGE" if len(values) == 1 else "CLASH"; count[kind] += 1
            print(f"  {kind}  {label}: 3D Builds can't build it. {why[1][:150] if why else err[:150]}", flush=True)
            if not values: return False   # no parameter will help until the part itself builds
            continue
        # a thread may start anywhere round its rod, so a threaded part is right if one of ten starts matches
        turns = [None] + ([i / 10 + 0.03 for i in range(10)] if kernel and "thread(" in text else [])
        for turn in turns:
            (tmp / "c.scad").write_text(src if turn is None else src.replace("THREAD_TURN = undef;", f"THREAD_TURN = {turn};", 1)); t = time.time()
            (tmp / "o.stl").unlink(missing_ok=True)
            r = subprocess.run(["node", str(repo / "test/run.mjs"), "-", str(tmp / "o.stl")], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(tmp / "c.scad")))
            if turn is None: seconds = time.time() - t
            out = r.stdout + r.stderr
            problem = render_problem(out)
            plate = re.findall(r'PARTDOWN ERROR ([^"\n]*)', out); notes = re.findall(r'PARTDOWN WARNING ([^"\n]*)', out); good, how = True, ""
            if plate: good, how = False, "error plate: " + plate[0]
            elif problem: good, how = False, "OpenSCAD error: " + problem
            elif r.returncode != 0: good, how = False, "renderer failed: " + out[-200:]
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
    return not (count["bad"] or narrow or count["CLASH"])


def draws(scad, values):
    """Draws a customiser with these settings: (the size of what it drew or None, what went wrong)."""
    tmp = pathlib.Path(tempfile.mkdtemp()); (tmp / "c.scad").write_text(set_sliders(scad, values)); out = tmp / "o.stl"
    r = subprocess.run(["node", str(repo / "test/run.mjs"), "-", str(out)], capture_output=True, text=True, env=dict(os.environ, PD_SCAD=str(tmp / "c.scad"))); said = r.stdout + r.stderr
    plate = re.findall(r'PARTDOWN ERROR ([^"\n]*)', said)
    if plate or render_problem(said) or r.returncode or not out.exists(): return None, "error plate: " + plate[0] if plate else render_problem(said) or said[-200:]
    return box(out), ""


def check_several(groups, scad, sliders, words=()):
    """Checks each part by itself, then draws every piece as it starts and with its sliders at both ends."""
    good = True
    for text in dict.fromkeys(t for group in groups for t in group):
        print(f"{name_of(text)}:", flush=True); own = [w for w in words if quoted_words(w.words, text)]; one, one_sliders, _ = convert(text, words=own)
        good &= check(text, one, one_sliders, own)
    print("All together:", flush=True); piece = [p for p in sliders if p.name in ("piece", "which_piece") and len(groups) > 1][:1]; rest = [p for p in sliders if p not in piece]
    for i, group in enumerate(groups):
        for label, values in [("as it starts", {})] + ([(f"every slider at its {end}", {p.name: getattr(p, end[:-3]) for p in rest}) for end in ("lowest", "highest")] if rest else []):
            size, why = draws(scad, {**values, **({piece[0].name: i} if piece else {})}); good &= size is not None
            print(f"  {'ok  ' if size else 'BAD '}  {' and '.join(name_of(t) for t in group)}, {label}: " + ("{} x {} x {} mm".format(*size) if size else why), flush=True)
    return good


def main():
    p = argparse.ArgumentParser(description="Turn a 3D Builds part into a MakerWorld customiser with a slider or a dropdown for each parameter. Give several parts for a dropdown that picks one, and join parts with + to draw them together, each in its own colour: plate.part.txt+words.part.txt",
                                epilog="The whole route is in docs/publish-a-customiser.md.")
    p.add_argument("parts", nargs="+", metavar="part", help="the part's text, a .part.txt file, or several"); p.add_argument("out", type=pathlib.Path, help="the customiser to write, a .scad file")
    p.add_argument("--title", help="first line of the file (default: the part's name)"); p.add_argument("--by", help="your name, for the credit line"); p.add_argument("--licence", "--license", help='your licence, such as "CC BY 4.0"')
    p.add_argument("--text", action="append", default=[], metavar="NAME=WORDS:HELP[:WIDEST]", help="let people type their own words in place of WORDS, at most WIDEST mm wide; can be given more than once")
    p.add_argument("--check", action="store_true", help="draw it at both ends of every slider and pairs of ends together"); p.add_argument("--hide-notes", action="store_true", help="don't show a CHECK note beside the part, once you're happy with how it is drawn")
    p.add_argument("--reader", type=pathlib.Path, default=here / "PartdownReader.scad", help=argparse.SUPPRESS)
    a = p.parse_args(); groups = [[pathlib.Path(f).read_text() for f in ([g] if pathlib.Path(g).exists() else g.split("+"))] for g in a.parts]; texts = [t for group in groups for t in group]; several = len(texts) > 1
    everything = "\n".join(texts); words = [words_of(w, everything) for w in a.text]
    clash = [w.name for w in words if w.name in [q.name for q in params_of(everything)] + [o.name for o in words if o is not w]]
    if clash: sys.exit(f"Two settings would be called {clash[0]}. Give the words another name.")
    options = (a.title, a.by, a.licence, a.hide_notes, a.reader, words)
    scad, sliders, fixed = convert_several(groups, *options) if several else convert(texts[0], *options); a.out.write_text(scad)
    print(f"{a.out}: {len(sliders)} parameter{'' if len(sliders) == 1 else 's'} to change" + (": " + ", ".join(s.name + (" (dropdown)" if s.choices else "") for s in sliders) if sliders else ""))
    if several: print("Pieces: " + ", ".join(" + ".join(name_of(t) for t in group) for group in groups))
    if words: print("Words to type: " + ", ".join(w.name for w in words))
    if fixed: print("Fixed, because it has no range: " + ", ".join(s.name for s in fixed))
    if not (a.by and a.licence): print('Add --by "Your name" and --licence "..." before you publish.')
    if a.check: sys.exit(not (check_several(groups, scad, sliders, words) if several else check(texts[0], scad, sliders, words)))


if __name__ == "__main__": main()
