# partdown-to-scad

Design a part with Claude, then publish it as a MakerWorld customiser with a slider for every size.

Partdown is the text language that Claude's 3D Builds writes its parts in. This project reads that text and draws the part in OpenSCAD, so it runs in MakerWorld's Parametric Model Maker. There are two ways to use it:

1. [Turn a part into a customiser](#1-turn-a-part-into-a-customiser) with sliders, and publish it.
2. [Paste a part and print it](#2-paste-a-part-and-print-it), from your phone if you like.

## 1. Turn a part into a customiser

![A box designed in 3D Builds, open in MakerWorld's Parametric Model Maker with a slider for each size](docs/images/box-customiser.png)

In the chat where you designed the part, ask Claude:

> Turn this part into a MakerWorld customiser with github.com/cauldnz/partdown-to-scad. Follow skill/partdown-to-customiser/SKILL.md in that repo.

Or run it yourself:

```
python3 src/partdown2scad.py examples/box_with_lid.part.txt box.scad --title "Box with a lid" --by "Your name" --licence "CC BY 4.0" --check
```

You get one `.scad` file with a slider for each `param` that has a range. Upload it to MakerWorld as a parametric model. People who open it see your sizes and nothing else: there is no text to paste. `--check` draws both ends of every slider first, so you know they all work.

**[The full guide](docs/publish-a-customiser.md)** goes from designing a part with good sliders to publishing it.

## 2. Paste a part and print it

`src/PartdownReader.scad` is a customiser with a text box. Paste a part from Claude, press Generate, and print it. A second box changes sizes without editing the text: `width = 60 mm, thick = 4 mm`.

If the reader meets something it can't draw, it draws a plate that names it. If it leaves an edge sharp, it says so in a note beside the part. Send Claude a screenshot of either one and it rewrites the part. Found a part that comes out wrong? [Open an issue](../../issues/new/choose).

## What it can draw

Extrudes, cuts, revolves, holes, lofts, sweeps, tubes, threads, gears, splines, lettering, boxes with lids, copies, and rounded or beveled edges. The full list, and what to write instead of the rest, is in [docs/supported.md](docs/supported.md).

On 387 test parts, 364 (94%) match 3D Builds and the other 23 get a plate or a note. [docs/testing.md](docs/testing.md) has the details.

## Asking Claude for parts that work

Two skills tell Claude how to use this project. Add either one to Claude, or point Claude at the file.

- `skill/partdown-to-customiser/SKILL.md`: turn a part into a customiser with sliders.
- `skill/partdown-reader/SKILL.md`: write a part that the reader can draw, and fix one that gets a plate or a note.

## Running it yourself

The converter needs Python 3.10 or later. To open its files on your own computer you need OpenSCAD 2026 or a recent nightly build, started with `--enable=roof`, and [BOSL2](https://github.com/BelfrySCAD/BOSL2) 2.0.716. MakerWorld already has both.

## Licence and credits

[CC BY 4.0](LICENSE). A customiser made with `partdown2scad.py` has this project's drawing code inside it, so keep the credit line in its header. Your part stays yours, under the licence you choose.

- [BOSL2](https://github.com/BelfrySCAD/BOSL2) (BSD 2-Clause) does the threads, sweeps and lofts. It isn't included here.
- `examples/pump_ring.part.txt` is a sizing ring for Max Puschmann's V2 peristaltic pump (CC BY).

Partdown and 3D Builds are Anthropic's. This project is mine.
