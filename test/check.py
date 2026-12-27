#!/usr/bin/env python3
"""Draws every part in test/parts and examples and compares it with what 3D Builds makes of the same text.

python3 test/check.py            needs no 3D Builds: the answers are stored in test/expected/ (size, volume and 300 points on the surface)
python3 test/check.py --record   works the answers out again with the 3D Builds kernel (see docs/testing.md), for new or changed parts
python3 test/check.py slot       only the parts with "slot" in their name

A part passes when it is right, or when its text says `// expect: note` and it is drawn with a CHECK note, or `// expect: plate` and it gets
the error plate. A part that is expected to have a note but comes out right fails too, so that the list stays honest."""
import sys, os, re, json, pathlib, subprocess, struct, time
from concurrent.futures import ThreadPoolExecutor
import numpy as np, igl
here = pathlib.Path(__file__).resolve().parent; repo = here.parent; EXP = here / "expected"; TMP = here / ".cache/check"; TMP.mkdir(parents=True, exist_ok=True); EXP.mkdir(exist_ok=True)
record = "--record" in sys.argv; only = [a for a in sys.argv[1:] if not a.startswith("-")]
name = lambda f: f.name.replace(".part.txt", "")
parts = [f for f in sorted(here.glob("parts/*.part.txt")) + sorted(repo.glob("examples/*.part.txt")) if not only or any(o in f.name for o in only)]

def stl(p):
    b = pathlib.Path(p).read_bytes(); n = struct.unpack("<I", b[80:84])[0]
    return np.frombuffer(b, dtype=np.dtype([("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")]), count=n, offset=84)["v"].astype(np.float64)
def measure(v):
    q = v.reshape(-1, 3); return q.min(0), q.max(0), abs(np.einsum("ij,ij->i", v[:, 0], np.cross(v[:, 1], v[:, 2])).sum() / 6)
def area(v): return np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1).sum() / 2
def sample(v, n):
    a = np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1); r = np.random.default_rng(1); i = r.choice(len(v), n, p=a / a.sum())
    return np.einsum("ij,ijk->ik", r.dirichlet([1, 1, 1], n), v[i])
def text(f): return re.sub(r"^\s*// expect:.*\n", "", f.read_text(), flags=re.M)

def one(f):
    n = name(f); want = (re.search(r"// expect: (\w+)", f.read_text()) or [0, "right"])[1]; e = EXP / f"{n}.json"
    if not e.exists(): return n, False, "no stored answer: run with --record", 0
    src, out = TMP / f"{n}.part.txt", TMP / f"{n}.stl"; src.write_text(text(f)); out.unlink(missing_ok=True); t = time.time()
    r = subprocess.run(["node", str(here / "run.mjs"), str(src), str(out)], capture_output=True, text=True, timeout=300); o = r.stdout + r.stderr; sec = time.time() - t
    if "PARTDOWN ERROR" in o: got, why = "plate", re.search(r'PARTDOWN ERROR ([^"\n]*)', o)[1]
    elif not out.exists(): got, why = "blank", o[-200:]
    else:
        x = json.loads(e.read_text()); v = stl(out); lo, hi, vol = measure(v)
        size = max(np.abs(lo - x["lo"]).max(), np.abs(hi - x["hi"]).max()); dv = 100 * (vol / x["volume"] - 1)
        d = np.sqrt(igl.point_mesh_squared_distance(np.array(x["points"]), v.reshape(-1, 3), np.arange(len(v) * 3).reshape(-1, 3).astype(np.int64))[0])
        # the volume limit is tight because these parts are simple, and a rounding on the wrong edge is only a sliver
        da = 100 * (area(v) / x["area"] - 1)   # a film inside the solid has no volume, but it has area
        ok = abs(da) <= 0.1 and size <= 0.1 and abs(dv) <= x.get("volume_within", 0.1) and d.max() <= 0.2; notes = re.findall(r'PARTDOWN WARNING ([^"\n]*)', o)
        got, why = "note" if notes else "right" if ok else "WRONG", f"box off {size:.3f} mm, volume {dv:+.3f}%, area {da:+.2f}%, surface off {d.max():.3f} mm" + (" | " + notes[0][:90] if notes else "")
    return n, got == want, (f"{got}, expected {want}: " if got != want else "") + why, sec

if __name__ == "__main__":
    # OpenSCAD lets a second function with the same name replace the first without a word
    names = re.findall(r"^(?:function|module) \w+", (repo / "src/PartdownReader.scad").read_text(), re.M); twice = sorted({n for n in names if names.count(n) > 1})
    if twice: sys.exit("defined twice in the reader: " + ", ".join(twice))
    if record:
        import importlib; a = sys.argv; sys.argv = ["scoreboard.py", "repo"]; sys.path.insert(0, str(here)); sb = importlib.import_module("scoreboard"); sys.argv = a
        for f in parts:
            t = TMP / f"{name(f)}.part.txt"; t.write_text(text(f)); ref, err = sb.kernel(str(t))
            if err: sys.exit(f"{name(f)}: 3D Builds can't build it: {err}")
            v = stl(ref); lo, hi, vol = measure(v)
            (EXP / f"{name(f)}.json").write_text(json.dumps(dict(lo=lo.round(4).tolist(), hi=hi.round(4).tolist(), volume=round(vol, 3), area=round(area(v), 3), points=sample(v, 300).round(3).tolist()), separators=(",", ":")) + "\n")
    with ThreadPoolExecutor(os.cpu_count() or 2) as ex: res = list(ex.map(one, parts))
    for n, ok, why, sec in res: print(f"{'pass' if ok else 'FAIL'}  {n:28s} {sec:5.1f} s  {why}")
    bad = [r for r in res if not r[1]]; print(f"{len(res) - len(bad)} of {len(res)} pass"); sys.exit(bool(bad))
