# How 3D Builds works

3D Builds is part of Claude. You describe a real object, and Claude designs it as a 3D model that you can change, try out and print. Under the model is a short piece of text called Partdown, and that text is what this project turns into a customiser.

![The peg rail in Claude's 3D Builds](images/claude-chat.jpg)

- [Start a design](#start-a-design)
- [What you can do with it](#what-you-can-do-with-it)
- [Underneath: Partdown](#underneath-partdown)
- [Get the text out](#get-the-text-out)
- [Where this project fits](#where-this-project-fits)
- [Anthropic's own pages](#anthropics-own-pages)

## Start a design

3D Builds comes with Claude's Pro, Max and Ultra plans. [Start a new design](https://claude.ai/new/3d-builds), or ask in any chat:

> Use 3D Builds to design a hook that hangs over my 10 mm shower door. I'll print it in PETG.

Say what it's for, what it has to fit, and how you'll make it. A photo or a sketch helps. Then keep talking: "make it wider", "add a second hook", "round that corner".

## What you can do with it

| In 3D Builds | What it does |
| --- | --- |
| **Change** | Click a spot on the model and say what should be different there |
| **Parts** | Open a part and set its parameters: a length, an angle, a count, a choice |
| **Measure**, **Section**, **Explode** | Check a distance, or look inside |
| **Try it** | Use the object in a small scene with real physics |
| **Build it** | The parts to make, the steps, and a 3MF for your printer |
| **Share**, then **Export** | STL, 3MF or STEP |

![The peg rail's parameters in 3D Builds](images/claude-parameters.jpg)

## Underneath: Partdown

Claude writes the part as a list of steps, and 3D Builds follows them to make the solid. Change a number and it follows them again. That is how a design can have parameters. In the picture above, the parameters in Claude's text on the left are the same ones as in the panel on the right.

This is [the peg rail](../examples/peg_rail.part.txt), step by step:

![The peg rail in four steps: the board, its edge softened, one peg, and copies of the peg along the board](images/partdown-steps.png)

**First, what can change.** Each `param` has a name, a starting value, a range and a label.

```
param pegs: count = 4 in 2..5 "Number of pegs"
param spacing = 40 mm in 25..45 mm "Distance between pegs"
```

**Then, what follows from it.** A `let` is worked out from the parameters, so the board grows when you add a peg.

```
let board = pegs * spacing
```

**1. The board.** Draw a flat outline, take two screw holes out of it, and push it up into a solid.

```
sketch face on xy { outline = rect(board, 36 mm, corner: 17 mm) - circle(d: 5 mm, center: [-screw_x, screw_y]) - circle(d: 5 mm, center: [screw_x, screw_y]) }
back = extrude(face, 8 mm)
```

**2. Soften its edge.** Every step has a name, and later steps use it. `back.top` is the top of the board and `back.sides` is its sides, so the edge between them is easy to point at.

```
back_soft = fillet(edges(back.top, back.sides), 2 mm)
```

**3. One peg.** `root` is a small tilted plane where the first peg starts. The outline is drawn on it, then pushed out by `reach`.

```
frame root = place(origin: [-(pegs - 1) * spacing / 2, 0, 8 mm], z: [0, sin(tilt), cos(tilt)], x: [1, 0, 0])
sketch peg_end on root { o = ngon(sides, d: 12 mm) }
peg = extrude(peg_end, reach, from: -5 mm)
peg_soft = fillet(edges(peg.end, peg.sides), 1.5 mm)
```

**4. Copy it along the board.** As many as `pegs` says.

```
row = repeat(peg + peg_soft, count: pegs, by: [spacing, 0, 0])
```

You don't need to write any of this. It helps to know it's there, because you can ask Claude for a change in the same terms: "make the tilt a parameter, from 0 to 25 degrees".

A design can hold several parts that fit together, each with its own text. The reader takes one part at a time, and the converter puts several into one customiser.

## Get the text out

Ask in the chat:

> Give me the Partdown for this part, without comments.

Claude answers with one block of text. Its copy button takes all of it.

![Claude's answer with the peg rail's Partdown and its copy button, beside the part in 3D Builds](images/claude-partdown.jpg)

## Where this project fits

| You want | Use |
| --- | --- |
| To print the part yourself | **Build it** in 3D Builds, then **Download 3MF** |
| Other people to change it and print it, on MakerWorld | [Publish it as a customiser](publish-a-customiser.md) |
| To change and print it from your phone, or pass the text to a friend | [Partdown Reader on MakerWorld](https://makerworld.com/en/models/3919636) |

[What the reader draws](supported.md) lists the parts of Partdown that this project understands.

## Anthropic's own pages

- [Get started with Claude 3D Builds](https://support.claude.com/en/articles/19151300-get-started-with-claude-3d-builds): the help page. Plans, editing, testing, exports and limits.
- [Turn ideas into physical objects](https://claude.com/resources/articles/claude-3d-builds): what it's for, with examples.
- [Introducing Claude 3D Builds](https://claude.com/changelog/design-3d-parts-in-claude): the launch note.
