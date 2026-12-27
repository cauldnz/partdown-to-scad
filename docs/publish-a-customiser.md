# From a 3D Builds design to a MakerWorld customiser

You design a part with Claude in 3D Builds. This turns it into a customiser that anyone can open on MakerWorld, change and print. You don't write any OpenSCAD. New to 3D Builds? Start with [how it works](how-3d-builds-works.md).

![The peg rail on MakerWorld, with sliders for the number of pegs, their spacing, tilt and length, and dropdowns for their shape and the screw holes](images/makerworld-peg-rail.png)

1. [Design the part, and choose what people can change](#1-design-the-part)
2. [Convert it](#2-convert-it)
3. [Check everything people can change](#3-check-it)
4. [Try it on MakerWorld](#4-try-it-on-makerworld)
5. [Publish it](#5-publish-it)

## The quick way: ask Claude

In the chat where you designed the part, say:

> Turn this part into a MakerWorld customiser with github.com/cauldnz/partdown-to-scad. Follow skill/partdown-to-customiser/SKILL.md in that repo. My name is ..., and the licence is CC BY 4.0.

Claude does steps 1 to 3 and gives you a `.scad` file. Carry on from [step 4](#4-try-it-on-makerworld). The rest of this page is the same route by hand, and explains what makes a good customiser.

## 1. Design the part

![The peg rail's parameters in 3D Builds](images/claude-parameters.jpg)

Every `param` with a range becomes something people can change. Everything else stays fixed.

```
param pegs: count = 4 in 2..5 "Number of pegs"
```

| In the design | On MakerWorld |
| --- | --- |
| `pegs` | The name, in bold. Pick a word a stranger understands |
| `4` | Where the slider starts |
| `2..5` | Both ends of the slider |
| `"Number of pegs"` | The help text beside the name |
| A `param` with no range | Fixed. Use it for what people shouldn't change |

A parameter can be far more than a length. These are all in [the peg rail](../examples/peg_rail.part.txt):

| To let people change | Write | They get |
| --- | --- | --- |
| How many | `param pegs: count = 4 in 2..5 "Number of pegs"` | A slider in whole steps |
| A length | `param reach = 35 mm in 20..60 mm "Length of a peg"` | A slider in mm |
| An angle | `param tilt = 10 deg in 0..25 deg "How far the pegs tip up"` | A slider in degrees |
| Which version | `param shape: count = 1 in 0..2 "Shape of the pegs: 0 round, 1 six-sided, 2 square"` | A dropdown: Round, Six-sided, Square |
| Yes or no | `param screw_holes: count = 1 in 0..1 "Screw holes: 0 no, 1 yes"` | A dropdown: No, Yes |

A dropdown needs a name for every number in the range. In the design, use the number to pick from a list: `let sides = [48, 6, 4][shape]`.

Ask Claude for these while you design:

- **A few good ones.** Five or six that people care about. Take the range off the rest.
- **Ranges that work.** A slider's ends should make a part you'd be happy to see printed. Wide ranges break where a wall gets too thin or two holes meet.
- **Let one drive the rest.** With `let board = pegs * spacing`, the board grows when someone adds a peg.
- **A slider for each fit.** A `gap` from 0.1 to 0.4 mm lets people tune a lid or a peg to their own printer.
- **Self-contained parts.** Each part's text has to stand by itself, without using another part's file. A box and its lid can be two parts, with the parameters they share written the same in both. See [Several parts](#several-parts).
- **Flat side down.** The customiser draws the part as you designed it, so design it the way up it prints.

Parameters are numbers and choices. For lettering that people type themselves, put sample words in the part, such as `text("HELLO", ...)`, and open them up when you convert (step 2).

What the part may contain is in [supported.md](supported.md). Give Claude that page at the start and it stays inside it.

## 2. Convert it

You need Python 3.10 or later and this repo:

```
git clone https://github.com/cauldnz/partdown-to-scad
cd partdown-to-scad
```

Ask Claude for the part's Partdown text as a file, for example `box.part.txt`. Then:

```
python3 src/partdown2scad.py box.part.txt box.scad --title "Box with a lid" --by "Your name" --licence "CC BY 4.0"
```

```
box.scad: 7 parameters to change: width, depth, height, wall, lid, gap, piece (dropdown)
```

It also names any parameter that stays fixed. `box.scad` is the whole customiser in one file.

### Several parts

Give the converter more than one part and people get a dropdown to pick a piece. Only the piece they pick is worked out, so it stays quick. [The tub](../examples/tub.part.txt) and [its lid](../examples/tub_lid.part.txt):

```
python3 src/partdown2scad.py examples/tub.part.txt examples/tub_lid.part.txt tub.scad --title "Tub with a lid" --by "Your name" --licence "CC BY 4.0"
```

```
tub.scad: 5 parameters to change: piece (dropdown), width, depth, wall, gap
Pieces: Tub, Lid
```

Join parts with `+` to draw them together, where they are, each in its own `color`. That's how to do a sign in two filaments: [a plate](../examples/sign_plate.part.txt) and [the words on it](../examples/sign_words.part.txt).

```
python3 src/partdown2scad.py examples/sign_plate.part.txt+examples/sign_words.part.txt sign.scad --title "Workshop sign" --by "Your name" --licence "CC BY 4.0"
```

You can mix the two: `box.part.txt+badge.part.txt lid.part.txt box.scad` gives a dropdown with the box and its badge, or the lid.

A parameter with the same name in several parts is one setting. It has to start at the same value in each, and its range is what they all allow. In 3D Builds, ask Claude for the parts of an assembly as separate Partdown texts, each with its own copy of the parameters it uses, and each lying the way it prints.

### Words that people type

`--text` turns words in the part into a text box. [The name tag](../examples/name_tag.part.txt) says HELLO:

```
python3 src/partdown2scad.py examples/name_tag.part.txt name_tag.scad --text "words=HELLO:Your words:length - 20" --by "Your name" --licence "CC BY 4.0"
```

`words` is the name of the setting, `HELLO` the words in the part that it replaces, and `Your words` the help text. The last bit is how wide the words may be: a number of mm, or a sum with your parameters in it. Longer words get smaller to fit. Leave it out and they keep their size: allow about the letter height for each capital, and a little less for small letters.

An empty box leaves the words out. Use `--text` again for a second line. Use `font:` in the part, because lettering without it is a thin line in 3D Builds and print letters here.

## 3. Check it

Once, to fetch OpenSCAD, BOSL2, the fonts and two Python packages (needs [Node](https://nodejs.org) 22):

```
test/setup.sh
```

Then add `--check`:

```
python3 src/partdown2scad.py box.part.txt box.scad --by "Your name" --licence "CC BY 4.0" --check
```

It draws the part as designed, at both ends of each slider, with each choice in a dropdown, with pairs of slider ends together (including one low and one high), and with every slider at its lowest and at its highest. Words that people type are drawn with one letter, a long name and nothing. This catches some clashes, not every possible combination. Each line gives the size of what it drew:

```
  ok    as it starts: 70.0 x 50.0 x 31.0 mm
  ok    width = 30: 30.0 x 50.0 x 31.0 mm
  ok    width = 200: 200.0 x 50.0 x 31.0 mm
```

| You see | Do this |
| --- | --- |
| `BAD ... error plate: grip: can't draw ...` | Tell Claude the words after `error plate`. [supported.md](supported.md) says what to write instead |
| `BAD ... error plate: fy: sqrt of a negative number (-375)` | Those settings give a sum with no answer, or a size of 0 or less. Narrow the sliders, or limit the value with `min` or `max` |
| `BAD ... OpenSCAD error: ...` | The export is not reliable, even if there is an STL. Fix the expression or narrow the ranges before publishing |
| `note: ... rounded edge left sharp` | Ask Claude to round that edge another way. If you're happy with it sharp, add `--hide-notes` |
| Something that looks wrong | Narrow that slider's range |
| `NARROW THE RANGE` | 3D Builds can't build that. Bring that end in |
| `CLASH` | Those ends don't work together. Narrow one of them if people are likely to go there |
| `CAN'T BUILD` | The text doesn't build as it is, often because it uses another file. Ask Claude to put everything in one part |

Move each slider to both ends in 3D Builds too, and look at the part. To have `--check` compare every one with 3D Builds for you, set `PD_KERNEL` as in [testing.md](testing.md). It needs `pip install numpy libigl`, which `test/setup.sh` runs for you. The last three lines of the table come from that.

## 4. Try it on MakerWorld

This is private. Nothing is published.

1. Open [Parametric Model Maker](https://makerworld.com/en/makerlab/parametricModelMaker) and sign in.
2. **Creator Portal**, then **Open SCAD File**, and pick your `.scad`.
3. Change a few things, press **Generate**, and look at the part each time.

## 5. Publish it

1. **Print it first.** MakerWorld asks for three photos of a real print, and a print shows whether the fits are right.
2. **Upload** the `.scad` under **Source Files**. It says **Passed** when MakerWorld has drawn it.
3. **Set how it prints.** A customised part uses the customiser's own print settings, not your print profile's. Open the customiser from the icon on the `.scad` file, press the gear beside **Assemble View**, set walls, infill and supports, then **Upload**. Do this again each time you replace the `.scad`.
4. **Add a print profile** with a few ready-made versions, for people who just want to press print.
5. **Pick your licence.** The part is yours. The drawing code in the file is CC BY 4.0, so leave its credit line where it is.
6. **Say what each parameter does** in the description, and which filament to use. Customised parts start out as PLA.

## Changing it later

Change the design in 3D Builds, convert it again, check it, and replace the `.scad` on your listing. Keep the names of the parameters the same, so people's saved settings still make sense.
