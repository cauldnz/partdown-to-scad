---
name: partdown-to-customiser
description: Turn a part designed in Claude's 3D Builds into a MakerWorld customiser, one OpenSCAD file with a slider for each size. Use when someone wants to publish a 3D Builds or Partdown design as a parametric or customisable MakerWorld model, asks for a .scad of it, or wants sliders for its sizes.
---

# 3D Builds part to MakerWorld customiser

You hand over one `.scad` file with a slider for every `param` that has a range. The user uploads it to MakerWorld. The full guide for people is `docs/publish-a-customiser.md`.

## 1. Get the tools

```
git clone --depth 1 https://github.com/cauldnz/partdown-to-scad && cd partdown-to-scad && test/setup.sh
```

`setup.sh` needs Node 22. It fetches OpenSCAD, BOSL2 and the fonts, which `--check` uses.

## 2. Get the part ready

Work on a copy of the part's text, `NAME.part.txt`, with one part in it: no assembly, no `import`, no use of another file. Read `docs/supported.md` and replace what the reader can't draw.

Then look at each `param` as a stranger would:

- **Sliders:** keep a range on the five or six sizes people will want to change. Take the range off the others.
- **Names:** MakerWorld shows the name in bold and the label beside it. Rename `w` to `width`. Give each a label.
- **Ranges:** both ends must build and be worth printing.
- **Links:** sizes that belong together come from one `param` through `let`.
- **More than one piece:** a `count` that picks the piece, `param piece: count = 0 in 0..1 "0 for the box, 1 for the lid"`, and lists indexed by it. `examples/box_with_lid.part.txt` shows how.
- **Way up:** the part is drawn as written. Turn it so that it prints flat side down.

If you change the design, not just names and ranges, build it in 3D Builds again and tell the user what changed.

## 3. Convert and check

```
python3 src/partdown2scad.py NAME.part.txt NAME.scad --title "..." --by "..." --licence "..." --check
```

Ask the user for the name and the licence if you don't have them.

- `BAD`: rewrite the step it names, using `docs/supported.md`.
- `note:` something is drawn differently from 3D Builds. Rewrite the step. Use `--hide-notes` only when the user has seen the difference and is happy.
- `NARROW THE RANGE`: 3D Builds can't build that size. Bring that end in.
- `CLASH`: two ends don't work together. Narrow one if people are likely to go there, or limit it with `min` or `max` in a `let`.
- `NOT ONE PART`: the text needs another file. Put its sizes in as `param`s.
- Compare the size on the first line with the part in 3D Builds: they agree within 0.1 mm.

Without `PD_KERNEL` the check shows that every size draws, not that it matches. So build the part in 3D Builds at both ends of each slider as well, or set `PD_KERNEL` as in `docs/testing.md` and the check does it for you.

Don't hand over a file while any line says `BAD`, `NARROW THE RANGE` or `NOT ONE PART`.

## 4. Hand it over

Give the user the `.scad`, a list of its sliders, and these steps:

1. Try it privately: makerworld.com, Parametric Model Maker, **Creator Portal**, **Open SCAD File**.
2. Print one and take three photos. MakerWorld asks for them.
3. Upload the `.scad` under **Source Files**.
4. Set walls, infill and supports in the customiser's own gear. A customised part doesn't use the print profile's settings.

Leave the drawing code's credit line in the file. The design is the user's, under the licence they chose.
