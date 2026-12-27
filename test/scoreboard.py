#!/usr/bin/env python3
"""The scoreboard. The bar: nothing drawn wrong without a note, nothing blank, 90% right on the first paste.

Each part is drawn by the reader the way MakerWorld delivers it and compared with the 3D Builds kernel.
  right    matches the kernel   message  honest error plate   wrong  drawn, doesn't match, no plate   blank  no model or > 150 s
  noted    drawn, doesn't match, and a CHECK note says what was left out (read these by hand: the note must cover the whole miss)
  n/a      the kernel can't build the text on its own (needs sibling files, or invalid): not counted
Match = size within tol, box within 1.5 tol, volume within 1% (or the surfaces within 0.05 mm everywhere: on hair-thin wires the kernel's own mesh is 2% light), and the surfaces close BOTH ways (99% of points within 1.5 tol,
worst point within 5 tol); tol = 0.1 mm, or 0.01% of the longest side on very large parts. Both ways, so a missing feature counts.
Kernel solids are cached in test/.cache/kernel, keyed by the text, so a rerun costs only the reader's time.

python3 scoreboard.py [set ...] [--reader x.scad] [--name label] [--only substring] [--jobs 2]
Results: test/.cache/results/<label>.tsv ; every run is complete (no resume), and prints the change against --base label."""
import sys, os, re, glob, subprocess, collections, pathlib, hashlib, struct, time
from concurrent.futures import ThreadPoolExecutor
import numpy as np, igl
here = pathlib.Path(__file__).resolve().parent; repo = here.parent
KERNEL = pathlib.Path(os.environ.get("PD_KERNEL", "kernel")); LAB = KERNEL / "lab/project"   # a 3D Builds design's own kernel; cadpath holds the path of its program
CAD = (KERNEL / "cadpath").read_text().strip() if (KERNEL / "cadpath").exists() else ""
CACHE = here / ".cache/kernel"; OUT = here / ".cache/results"; CACHE.mkdir(exist_ok=True, parents=True); OUT.mkdir(exist_ok=True)
G = lambda p: sorted(glob.glob(str(p), recursive=True))
# The parts are not in this repo: they are other people's designs. PD_PARTS is a folder with one sub-folder per set, each holding *.part.txt files.
PARTS = pathlib.Path(os.environ.get("PD_PARTS", repo / "parts-private"))
SETS = {p.name: G(p / "**/*.part.txt") for p in sorted(PARTS.glob("*")) if p.is_dir()}
SETS["repo"] = G(here / "parts/*.part.txt") + G(repo / "examples/*.part.txt")
a = sys.argv[1:]; opt = lambda k, d=None: a[a.index(k) + 1] if k in a else d
reader = os.path.abspath(opt("--reader", str(repo / "src/PartdownReader.scad"))); name = opt("--name", "main"); only = opt("--only"); jobs = int(opt("--jobs", 2)); base = opt("--base")
sets = [x for x in a if x in SETS] or list(SETS)

def stl(p):
    b = pathlib.Path(p).read_bytes(); n = struct.unpack("<I", b[80:84])[0]
    return np.frombuffer(b, dtype=np.dtype([("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")]), count=n, offset=84)["v"].astype(np.float64)
def vol(v): return abs(np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() / 6)
def sample(v, n=6000):
    ar = np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1); rng = np.random.default_rng(1)
    i = rng.choice(len(v), n, p=ar / ar.sum()); w = rng.dirichlet([1, 1, 1], n); return np.einsum("ij,ijk->ik", w, v[i])
def dist(p, v): return np.sqrt(igl.point_mesh_squared_distance(p, v.reshape(-1, 3), np.arange(len(v) * 3).reshape(-1, 3).astype(np.int64))[0])
def kernel(f):
    t = pathlib.Path(f).read_text(); k = hashlib.sha256(t.encode()).hexdigest()[:20]; s, e = CACHE / (k + ".stl"), CACHE / (k + ".err")
    if s.exists(): return s, None
    if e.exists(): return None, e.read_text()
    tag = "sb_" + k[:12]; (LAB / (tag + ".part.txt")).write_text(t)
    try: r = subprocess.run([CAD, str(LAB), "--only", tag + ".part", "--fine", "--stl", str(s)], capture_output=True, text=True, cwd=str(KERNEL), timeout=240); o = r.stdout + r.stderr
    except subprocess.TimeoutExpired: o = "kernel timeout"
    (LAB / (tag + ".part.txt")).unlink(missing_ok=True)
    if "about x" in o and s.exists() and not re.search(r"^\s*(error|Error)", o, re.M): return s, None
    s.unlink(missing_ok=True); e.write_text(re.sub(r"\s+", " ", o)[:400]); return None, e.read_text()
def one(sf):
    """A full-length thread may start anywhere round the rod (the kernel's own start is arbitrary), so such a part is tried at 10 starts."""
    r = one_at(sf, reader)
    if r[2] in ("wrong", "noted") and "thread(" in open(sf[1]).read() and "THREAD_TURN = undef;" in open(reader).read():
        for i in range(10):
            q = OUT / f"{name}_turn_{i}.scad"; q.write_text(open(reader).read().replace("THREAD_TURN = undef;", f"THREAD_TURN = {i/10 + 0.03};", 1)); g = one_at(sf, str(q))
            if g[2] == "right": return (*g[:3], g[3] + f" (thread start {i/10 + 0.03:.2f})", r[4])
    return r
def part_name(s, f):   # with its folder, as two folders of one set may use the same name
    f = pathlib.Path(f); return (f.parent.name + "_" if f.parent.name != s else "") + f.name.replace(".part.txt", "")
def one_at(sf, reader):
    s, f = sf; n = part_name(s, f); t0 = time.time(); ref, err = kernel(f)
    if err: return s, n, "n/a", err[:160], 0
    m = OUT / f"{name}_{s}_{n}.stl"; m.unlink(missing_ok=True); t0 = time.time()
    try: r = subprocess.run(["node", str(here / "run.mjs"), f, str(m), ""], capture_output=True, text=True, timeout=150, env=dict(os.environ, PD_SCAD=reader)); o = r.stdout + r.stderr
    except subprocess.TimeoutExpired: return s, n, "blank", "over 150 s", 150
    sec = time.time() - t0
    er = sorted(set(re.sub(r"^\S+: ", "", e) for e in re.findall(r'PARTDOWN ERROR ([^"\n]*)', o)))
    if er: return s, n, "message", "; ".join(er)[:220], sec
    if not m.exists() or m.stat().st_size < 200: return s, n, "blank", re.sub(r"\s+", " ", o)[-200:], sec
    notes = "; ".join(sorted(set(x for x in re.findall(r'PARTDOWN WARNING ([^"\n]*)', o) if "Comments were found" not in x)))[:110]
    v, w = stl(m), stl(ref); lo, hi, L, H = v.reshape(-1, 3).min(0), v.reshape(-1, 3).max(0), w.reshape(-1, 3).min(0), w.reshape(-1, 3).max(0)
    ds, db, dv = abs((hi - lo) - (H - L)).max(), max(abs(lo - L).max(), abs(hi - H).max()), 100 * (vol(v) - vol(w)) / vol(w)
    d1, d2 = dist(sample(v), w), dist(sample(w), v); p99, mx = max(np.percentile(d1, 99), np.percentile(d2, 99)), max(d1.max(), d2.max())
    tol = max(0.1, 1e-4 * (H - L).max()); ok = ds <= tol and db <= 1.5 * tol and (abs(dv) <= 1 or (p99 <= 0.02 and mx <= 0.05)) and p99 <= 1.5 * tol and mx <= 5 * tol
    m.unlink(missing_ok=True) if ok else None
    return s, n, "right" if ok else ("noted" if notes else "wrong"), f"size {ds:.2f} box {db:.2f} vol {dv:+.2f}% p99 {p99:.2f} max {mx:.2f}" + (" | " + notes if notes else ""), sec
if __name__ == "__main__":
    work = [(s, f) for s in sets for f in SETS[s] if not only or only in f]
    log = open(OUT / f"{name}.log", "w")
    def logged(w):
        r = one(w); log.write("\t".join(map(str, r)) + "\n"); log.flush(); return r
    with ThreadPoolExecutor(jobs) as ex: res = list(ex.map(logged, work))
    (OUT / f"{name}.tsv").write_text("\n".join("\t".join(map(str, (*r[:4], f"{r[4]:.1f}"))) for r in res) + "\n")
    def line(nm, rows):
        c = collections.Counter(r[2] for r in rows); n = len(rows) - c["n/a"]
        return f"{nm:8s} {n:3d} counted: right {c['right']:3d} ({100*c['right']/max(n,1):3.0f}%)  message {c['message']:3d}  noted {c['noted']:3d}  wrong {c['wrong']:3d}  blank {c['blank']:3d}  (n/a {c['n/a']})"
    for s in sets: print(line(s, [r for r in res if r[0] == s]))
    print(line("ALL", res))
    if base and (OUT / f"{base}.tsv").exists():
        old = {tuple(l.split("\t")[:2]): l.split("\t")[2] for l in (OUT / f"{base}.tsv").read_text().splitlines()}
        for r in res:
            if old.get(r[:2]) and old[r[:2]] != r[2]: print(f"  {old[r[:2]]:>7s} -> {r[2]:7s} {r[0]}/{r[1]}  {r[3][:110]}")
