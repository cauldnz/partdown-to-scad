# partdown-to-scad

Design a part with Claude, then publish it as a MakerWorld customiser.

You describe what you want, and Claude designs it in 3D Builds. This project turns that design into an OpenSCAD customiser, so anyone can change it and print it on MakerWorld: how many pegs, what angle, which shape, with or without screw holes.

| Designed with Claude | Changed by anyone on MakerWorld |
| --- | --- |
| ![A chat with Claude, and the peg rail beside it in 3D Builds](docs/images/claude-partdown.jpg) | ![The same peg rail on MakerWorld, now with five long round pegs](docs/images/makerworld-peg-rail-changed.png) |

There are two ways to use it:

1. **[Publish your design as a customiser](#publish-your-design-as-a-customiser).** People get sliders and dropdowns.
2. **[Print a part straight from Claude](#print-a-part-straight-from-claude).** Nothing to install, and it works from your phone.

## New to 3D Builds?

3D Builds is part of Claude. You describe an object, and Claude designs it as a 3D model you can change, try out and print. Underneath, the design is a short list of steps in a text language called Partdown:

![The peg rail in four steps: the board, its edge softened, one peg, and copies of the peg along the board](docs/images/partdown-steps.png)

This project reads that text and rebuilds the part in OpenSCAD, which is what MakerWorld's customiser runs. **[How 3D Builds works](docs/how-3d-builds-works.md)** explains the rest. Anthropic's help page is [Get started with Claude 3D Builds](https://support.claude.com/en/articles/19151300-get-started-with-claude-3d-builds).

## Publish your design as a customiser

### 1. Design it with Claude

Ask Claude for a part in 3D Builds, and say what people should be able to change. For the peg rail:

> Design a wall rail with pegs for coats, to 3D print. Let people choose how many pegs, how far apart, how long, how far they tip up, and whether they're round, six-sided or square. Screw holes should be optional.

![Claude's answer beside the peg rail in 3D Builds](docs/images/claude-chat.jpg)

Each of those is a parameter. Change them in 3D Builds to see that they work: open **Parts** and click the part's name.

![The peg rail's parameters in 3D Builds](docs/images/claude-parameters.jpg)

**Try it** puts the part to work before you print anything.

![A coat hanging on the peg rail in Try it, beside the chat with Claude](docs/images/claude-try-it.jpg)

### 2. Ask Claude to convert it

In the same chat:

> Turn this part into a MakerWorld customiser with github.com/cauldnz/partdown-to-scad. Follow skill/partdown-to-customiser/SKILL.md in that repo.

Claude checks both ends of every slider, pairs of ends together and every choice, and gives you one `.scad` file. To run it yourself:

```
python3 src/partdown2scad.py examples/peg_rail.part.txt peg_rail.scad --title "Peg rail" --by "Your name" --licence "CC BY 4.0" --check
```

### 3. Upload it to MakerWorld

Counts, lengths and angles are sliders. Choices are dropdowns. Nobody sees any code.

![The peg rail on MakerWorld, with sliders and dropdowns](docs/images/makerworld-peg-rail.png)

A customiser can also have:

- **Words that people type**, such as a name on a tag. Long ones shrink to fit.
- **Several pieces**, such as a box and its lid, with a dropdown to pick one.
- **More than one colour**, one for each part.

![A two-colour sign on MakerWorld, with sliders for its length and height and a box to type the words](docs/images/makerworld-two-colour-sign.png)

**[The full guide](docs/publish-a-customiser.md)** covers what makes a good parameter, checking the result, print settings and publishing.

## Print a part straight from Claude

Open **[Partdown Reader on MakerWorld](https://makerworld.com/en/models/3919636)** and press **Customize**. Ask Claude for your part as Partdown text, paste it in, and press **Generate**. Then print it, from the website or the Bambu Handy app.

![A part pasted into Partdown Reader on MakerWorld](docs/images/makerworld-reader.png)

If it can't draw something, it says what. Send Claude a screenshot and it rewrites the part. Found one that comes out wrong? [Open an issue](../../issues/new/choose).

## What it can draw

Extrudes, cuts, revolves, holes, lofts, sweeps, tubes, threads, gears, splines, lettering, boxes with lids, copies, and rounded or beveled edges. The full list, and what to write instead of the rest, is in [docs/supported.md](docs/supported.md).

On 387 test parts, 364 (94%) match 3D Builds and the other 23 get a plate or a note. [docs/testing.md](docs/testing.md) has the details.

## Skills for Claude

Two skills tell Claude how to use this project. Add either one to Claude, or point Claude at the file.

- `skill/partdown-to-customiser/SKILL.md`: turn a part into a customiser.
- `skill/partdown-reader/SKILL.md`: write a part that the reader can draw, and fix one that gets a plate or a note.

## Running it yourself

`src/PartdownReader.scad` reads the Partdown and draws the part, and `src/partdown2scad.py` puts a part and the reader together into a customiser.

The converter needs Python 3.10 or later. To open its files on your own computer you need OpenSCAD 2026 or a recent nightly build, started with `--enable=roof`, and [BOSL2](https://github.com/BelfrySCAD/BOSL2) 2.0.716. MakerWorld already has both.

## Licence and credits

[CC BY 4.0](LICENSE). A customiser made with `partdown2scad.py` has this project's drawing code inside it, so keep the credit line in its header. Your part stays yours, under the licence you choose.

- [BOSL2](https://github.com/BelfrySCAD/BOSL2) (BSD 2-Clause) does the threads, sweeps and lofts. It isn't included here.
- `examples/pump_ring.part.txt` is a sizing ring for Max Puschmann's V2 peristaltic pump (CC BY).

Partdown and 3D Builds are Anthropic's. This project is mine.

### A note to Bambu Lab

You love building on open source. Bambu Studio grew out of PrusaSlicer, and MakerWorld's customiser runs OpenSCAD. So if you'd like this built into MakerWorld, help yourselves.

Completely unrelated: I'm saving hard for an H3C. 😉
