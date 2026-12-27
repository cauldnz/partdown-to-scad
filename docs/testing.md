# Testing

3D Builds is the reference: the reader is right when it draws what 3D Builds makes from the same text.

## Every change: `test/check.py`

```
test/setup.sh                       # once: BOSL2, fonts, OpenSCAD as WebAssembly (needs Node)
pip install numpy libigl
python3 test/check.py
```

It draws every part in `test/parts` and `examples`, and compares each with an answer stored in `test/expected`. It doesn't need 3D Builds, and GitHub runs it on every pull request. Text is delivered as MakerWorld does it, with line breaks turned into spaces.

A part passes when its box is within 0.1 mm, its volume and its surface area within 0.1%, and its surface within 0.2 mm at 300 points. Two comments change what's expected:

- `// expect: note`: the reader should leave an edge sharp and say so
- `// expect: plate`: the reader should refuse

To add a part, put it in `test/parts` and run `python3 test/check.py --record its_name`. Recording needs the 3D Builds kernel. Any 3D Builds design explains how to fetch its own. Point `PD_KERNEL` at a folder with a `cadpath` file (the path of the program) and an empty `lab/project` folder.

## After changing how edges are rounded: `test/fuzz.py`

`python3 test/fuzz.py 150 --seed 1` makes 150 random plates and boxes, with slots, holes, fillets, copies, shells and lips, and compares the reader with 3D Builds on each. It needs the kernel. It prints the parts that come out wrong with no note and keeps their text in `test/.cache/fuzz`. The same seed makes the same parts. Use a new seed after a fix, and turn each fault into a small part in `test/parts`.

## Before a release: `test/scoreboard.py`

This is a wider run over parts that aren't in this repo, because most are other people's designs. Put them in a folder with one sub-folder per set, set `PD_PARTS` to it, and run `python3 test/scoreboard.py --name before`. After a change, `--name after --base before` lists every part whose result moved. It needs the kernel.

The bar: nothing drawn wrong without a note, nothing blank, and 90% right on the first paste.

Last full run, 27 December 2026:

| Set | Counted | Right | Plate | Note | Wrong | Blank |
| --- | --- | --- | --- | --- | --- | --- |
| Public parts | 237 | 227 | 8 | 2 | 0 | 0 |
| MakerWorld models, rebuilt as Partdown | 91 | 81 | 2 | 8 | 0 | 0 |
| Real 3D Builds projects | 47 | 43 | 0 | 4 | 0 | 0 |
| Earlier rounds | 12 | 11 | 0 | 0 | 1 | 0 |
| All | 387 | 362 | 10 | 14 | 1 | 0 |

The wrong one is off by 0.6 mm at one small spot ([#10](../../../issues/10)). Earlier runs missed it, because the check samples random points.

What that number leaves out:

- 132 of the public parts were held back at first. On the first look, 115 of them were right, 7 wrong and 1 blank. The real faults were fixed afterwards, so they are no longer a blind test.
- 44 more parts aren't counted, because 3D Builds can't build them on their own.
- It only tests what those parts happen to use.
- Drawing right isn't printing right. No part drawn by the reader has been printed yet.
