---
name: partdown-to-customiser
description: Turn a part designed in Claude's 3D Builds into a MakerWorld customiser, one OpenSCAD file with a slider or a dropdown for each parameter. Use when someone wants to publish a 3D Builds or Partdown design as a parametric or customisable MakerWorld model, asks for a .scad of it, or wants sliders for its parameters.
---

# 3D Builds part to MakerWorld customiser

You hand over one `.scad` file with a slider or a dropdown for every `param` that has a range. The user uploads it to MakerWorld. The full guide for people is `docs/publish-a-customiser.md`.

## 1. Get the tools

```
git clone --depth 1 https://github.com/cauldnz/partdown-to-scad && cd partdown-to-scad && test/setup.sh
```

`setup.sh` needs Node 22. It fetches OpenSCAD, BOSL2 and the fonts, which `--check` uses, and installs `numpy` and `libigl`, which comparing with 3D Builds (`PD_KERNEL`) uses.

## 2. Get the part ready

Work on a copy of the part's text, `NAME.part.txt`, with one part in it: no assembly, no `import`, no use of another file. For a design with several parts, make one such text for each. Read `docs/supported.md` and replace what the reader can't draw.

Then look at each `param` as a stranger would:

- **What to offer:** keep a range on the five or six parameters people will want to change: lengths, but also how many, what angle, which version, with or without. Take the range off the others.
- **Names:** MakerWorld shows the name in bold and the label beside it. Rename `w` to `width`. Give each a label.
- **Ranges:** both ends must build and be worth printing.
- **Choices:** a `count` whose label names every number, `"Shape of the pegs: 0 round, 1 six-sided, 2 square"`, becomes a dropdown with those names. The design picks from a list, `[48, 6, 4][shape]`. `examples/peg_rail.part.txt` has a count, an angle, a choice and a yes or no.
- **Links:** let one `param` drive the rest through `let`.
- **More than one piece:** one text for each piece, all given to the converter in step 3: `box.part.txt lid.part.txt NAME.scad` makes a `piece` dropdown. Write shared parameters the same in each text: same name, value, unit and label.
- **More than one colour:** one text for each colour, each with its own `color`, joined with `+`: `plate.part.txt+words.part.txt NAME.scad`. They are drawn where they are, so model the words standing on the plate. `examples/sign_plate.part.txt` and `examples/sign_words.part.txt` show how.
- **Words that people type:** put sample words in the part with a `font:`, then add `--text "words=HELLO:Your words:length - 20"` in step 3: the setting's name, the words it replaces, the help text, and how wide they may be (mm, or a sum with the parameters). `examples/name_tag.part.txt` shows how.
- **Way up:** the part is drawn as written. Turn it so that it prints flat side down.

If you change the design, not just names and ranges, build it in 3D Builds again and tell the user what changed.

## 3. Convert and check

```
python3 src/partdown2scad.py NAME.part.txt NAME.scad --title "..." --by "..." --licence "..." --check
```

Ask the user for the name and the licence if you don't have them.

- `BAD`: rewrite the step it names, using `docs/supported.md`, or narrow ranges that clash. An OpenSCAD error fails the check even if it writes an STL.
- `note:` something is drawn differently from 3D Builds. Rewrite the step. Use `--hide-notes` only when the user has seen the difference and is happy.
- `NARROW THE RANGE`: 3D Builds can't build that. Bring that end in.
- `CLASH`: two ends don't work together. Narrow one if people are likely to go there, or limit it with `min` or `max` in a `let`.
- `CAN'T BUILD`: the text doesn't build as it is. If it needs another file, put that file's values in as `param`s.
- Compare the overall size on the first line with the part in 3D Builds: they agree within 0.1 mm.

The check tries each end and dropdown choice, pairs of ends together, and all lows/all highs. It cannot check every combination. Without `PD_KERNEL` the check shows which tested settings draw, not that they match. So build the part in 3D Builds at both ends of each slider as well, or set `PD_KERNEL` as in `docs/testing.md` and the check does it for you.

Don't hand over a file while any line says `BAD`, `NARROW THE RANGE`, `CLASH` or `CAN'T BUILD`.

## 4. Hand it over

Give the user the `.scad`, a list of what people can change, and these steps:

1. Try it privately: makerworld.com, Parametric Model Maker, **Creator Portal**, **Open SCAD File**.
2. Print one and take three photos. MakerWorld asks for them.
3. Upload the `.scad` under **Source Files**.
4. Set walls, infill and supports in the customiser's own gear. A customised part doesn't use the print profile's settings.

Leave the drawing code's credit line in the file. The design is the user's, under the licence they chose.
