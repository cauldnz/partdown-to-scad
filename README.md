# partdown-to-scad

Design a part with Claude, then publish it as a MakerWorld customiser with a slider for every size.

Partdown is the text language that Claude's 3D Builds writes its parts in. This project reads that text and draws the part in OpenSCAD, so it runs in MakerWorld's Parametric Model Maker. There are two ways to use it.

## 1. Turn a part into a customiser

```
python3 src/partdown2scad.py examples/pump_ring.part.txt pump_ring.scad --title "Pump sizing ring" --by "Your name" --licence "CC BY 4.0"
```

You get one `.scad` file with a slider for each `param` that has a range. Upload it to MakerWorld as a parametric model. People who open it see your sizes and nothing else: there is no text to paste.

Add `--check` to compare both ends of every slider with 3D Builds before you publish. That needs the 3D Builds kernel ([docs/testing.md](docs/testing.md)).

## 2. Paste a part and print it

`src/PartdownReader.scad` is a customiser with a text box. Paste a part from Claude, press Generate, and print it, from a phone if you like. A second box changes sizes without editing the text: `width = 60 mm, thick = 4 mm`.

If the reader meets something it can't draw, it draws a plate that names it. If it only leaves an edge sharp, it says so in a note beside the part. It should never draw a wrong part without saying so. If it does, that's a bug: please [open an issue](../../issues/new/choose).

## What it can draw

Extrudes, cuts, revolves, holes, lofts, sweeps, tubes, threads, gears, splines, lettering, copies, and rounded or beveled edges. The full list, and what to write instead of the rest, is in [docs/supported.md](docs/supported.md).

On 387 test parts, 362 (94%) matched 3D Builds and 24 got a plate or a note. One was slightly wrong without a note, by 0.6 mm at the foot of a tab ([#10](../../issues/10)). [docs/testing.md](docs/testing.md) says how that's measured and what the number leaves out.

## Asking Claude for parts that work

`skill/partdown-reader/SKILL.md` tells Claude what this reader supports, and how to rewrite a part when it gets a plate or a note.

## Running it yourself

You need OpenSCAD 2026 or a recent nightly build, started with `--enable=roof`, and [BOSL2](https://github.com/BelfrySCAD/BOSL2) 2.0.716. MakerWorld already has both.

## Licence and credits

[CC BY 4.0](LICENSE). A customiser made with `partdown2scad.py` has this project's drawing code inside it, so keep the credit line in its header. Your part stays yours, under the licence you choose.

- [BOSL2](https://github.com/BelfrySCAD/BOSL2) (BSD 2-Clause) does the threads, sweeps and lofts. It isn't included here.
- `examples/pump_ring.part.txt` is a sizing ring for Max Puschmann's V2 peristaltic pump (CC BY).

Partdown and 3D Builds are Anthropic's. This project is independent, and isn't made or endorsed by Anthropic or MakerWorld.
