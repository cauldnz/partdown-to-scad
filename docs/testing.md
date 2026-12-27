# Testing

3D Builds is the reference: the reader is right when it draws what 3D Builds makes from the same text.

## Every change: `test/check.py`

```
test/setup.sh                       # once: BOSL2, fonts, OpenSCAD as WebAssembly (needs Node), numpy and libigl
python3 test/check.py
```

It draws every part in `test/parts` and `examples`, and compares each with an answer stored in `test/expected`. It doesn't need 3D Builds, and GitHub runs it on every pull request. Text is delivered as MakerWorld does it, with line breaks turned into spaces.

A part passes when its box is within 0.1 mm, its volume and its surface area within 0.1%, and its surface within 0.2 mm at 300 points. Two comments change what's expected:

- `// expect: note`: the reader should leave an edge sharp and say so
- `// expect: plate`: the reader should refuse

To add a part, put it in `test/parts` and run `python3 test/check.py --record its_name`. Recording needs the 3D Builds kernel. Any 3D Builds design explains how to fetch its own. Point `PD_KERNEL` at a folder with a `cadpath` file (the path of the program) and an empty `lab/project` folder.

## Values that can't be: `test/refused.py`

3D Builds refuses the square root of a negative number, a size of 0 and the like. `python3 test/refused.py` checks that the reader shows its error plate for each of these and says what is wrong. GitHub runs it on every pull request.

## After changing the converter: `test/convert.py`

It checks which sliders and dropdowns `src/partdown2scad.py` makes, and that the customiser draws the same solid as the reader. GitHub runs it on every pull request.

## After changing how edges are rounded: `test/fuzz.py`

`python3 test/fuzz.py 150 --seed 1` makes 150 random plates and boxes, with slots, holes, fillets, copies, shells and lips, and compares the reader with 3D Builds on each. It needs the kernel. It prints the parts that come out wrong with no note and keeps their text in `test/.cache/fuzz`. The same seed makes the same parts. Use a new seed after a fix, and turn each fault into a small part in `test/parts`.

## Before a release: `test/scoreboard.py`

This is a wider run over a private test set: parts that aren't in this repo, because most are other people's designs. Run `python3 test/scoreboard.py --name before`. After a change, `--name after --base before` lists every part whose result moved. It needs the kernel.

### Your private test set

Keep the designs you can't share in `parts-private/`, one sub-folder per set, each part as `name.part.txt`. Git ignores that folder. To keep it somewhere else, such as a private repo of your own, point `PD_PARTS` at it. The scoreboard adds this repo's own parts as the set `repo`.

When a private design shows a fault, it goes in two places:

1. **The design itself** goes in the private set.
2. **A small part you wrote that shows the same fault** goes in `test/parts`, where GitHub checks it on every pull request.

The bar: nothing drawn wrong without a note, nothing blank, and 90% right on the first paste.

Last full run, 27 December 2026:

| Set | Counted | Right | Plate | Note | Wrong | Blank |
| --- | --- | --- | --- | --- | --- | --- |
| Public parts | 237 | 228 | 7 | 2 | 0 | 0 |
| MakerWorld models, rebuilt as Partdown | 91 | 81 | 2 | 8 | 0 | 0 |
| Real 3D Builds projects | 47 | 43 | 0 | 4 | 0 | 0 |
| Earlier rounds | 12 | 12 | 0 | 0 | 0 | 0 |
| All | 387 | 364 | 9 | 14 | 0 | 0 |
