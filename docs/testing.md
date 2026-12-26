# Testing

3D Builds is the reference: the reader is right when it draws what 3D Builds makes from the same text.

## Every change: `test/check.py`

```
test/setup.sh                       # once: BOSL2, fonts, OpenSCAD as WebAssembly (needs Node)
pip install numpy libigl
python3 test/check.py
```

It draws every part in `test/parts` and `examples`, and compares each with an answer stored in `test/expected`. It doesn't need 3D Builds, and GitHub runs it on every pull request. Text is delivered as MakerWorld does it, with line breaks turned into spaces.

A part passes when its box is within 0.1 mm, its volume within 0.1% and its surface within 0.2 mm at 300 points. Two comments change what's expected:

- `// expect: note`: the reader should leave an edge sharp and say so
- `// expect: plate`: the reader should refuse

To add a part, put it in `test/parts` and run `python3 test/check.py --record its_name`. Recording needs the 3D Builds kernel. Any 3D Builds design explains how to fetch its own. Point `PD_KERNEL` at a folder with a `cadpath` file (the path of the program) and an empty `lab/project` folder.

## Before a release: `test/scoreboard.py`

This is a wider run over parts that aren't in this repo, because most are other people's designs. Put them in a folder with one sub-folder per set, set `PD_PARTS` to it, and run `python3 test/scoreboard.py --name before`. After a change, `--name after --base before` lists every part whose result moved. It needs the kernel.

The bar: nothing drawn wrong without a note, nothing blank, and 90% right on the first paste.

| Set | Counted | Right | Plate | Note | Wrong | Blank |
| --- | --- | --- | --- | --- | --- | --- |
| Public parts the reader was tuned on | 105 | 102 | 2 | 1 | 0 | 0 |
| Public parts held back | 132 | 125 | 6 | 1 | 0 | 0 |
| MakerWorld models, rebuilt as Partdown | 91 | 80 | 2 | 9 | 0 | 0 |
| Parts from real 3D Builds projects | 35 | 31 | 0 | 4 | 0 | 0 |
| Earlier rounds | 26 | 26 | 0 | 0 | 0 | 0 |
| All | 389 | 364 | 10 | 15 | 0 | 0 |

What that number leaves out:

- On the first look at the held-back parts, 115 of 132 were right, 7 wrong and 1 blank. The real faults were fixed afterwards, so that set is no longer a blind test.
- 44 more parts aren't counted, because 3D Builds can't build them on their own.
- It only tests what those parts happen to use.
- Drawing right isn't printing right. No part drawn by the reader has been printed yet.
