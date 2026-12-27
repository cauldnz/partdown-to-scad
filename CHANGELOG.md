# Changelog

## Unreleased

- Fixed: the pump ring could lose its bore when two sliders were changed together. Narrowed the ranges without changing the default or the 64 mm bore (#38).
- Fixed: the converter checks pairs of slider ends and fails on OpenSCAD errors, even if an STL was written (#38).

## 1.0.1, 2026-12-27

- Fixed: a `revolve`, or a `cut` round an axis, whose sketch lies to the left of the axis wasn't drawn, and gave no note. It is now drawn as 3D Builds does, part turns included (#32).
- Fixed: a part turn with shapes on both sides of the axis turned both the same way. The sketch now turns as one, like a hinge (#34).
- New: every release has a version number. It's in the reader, in every customiser the converter makes, and on the plates and notes, so a screenshot says which one drew it (#35).
- New: how to keep a private test set beside the public one ([docs/testing.md](docs/testing.md#your-private-test-set)).

## 1.0.0, 2026-12-27

The first public release, on MakerWorld and here.

- Changed: the 3D Builds screenshots show the whole Claude window, chat and all.
- New: a page on how 3D Builds works, what Partdown is, and where Anthropic's own pages are ([docs/how-3d-builds-works.md](docs/how-3d-builds-works.md), #27).
- New: a guide from a 3D Builds design to a MakerWorld customiser ([docs/publish-a-customiser.md](docs/publish-a-customiser.md)), and a skill that lets Claude do the conversion.
- New: a parameter that is a choice, such as `"Shape of the pegs: 0 round, 1 six-sided, 2 square"`, becomes a dropdown (#25).
- New: an example with a count, an angle, a choice and a yes or no (`examples/peg_rail.part.txt`).
- Changed: the reader's second box is called `parameters`. It was `sizes`.
- Fixed: the converter left out the slider after any parameter that has no label. It now makes one for every parameter with a range, in any length or angle unit, and names the ones that stay fixed (#21).
- New: `partdown2scad.py --check` works without 3D Builds. It draws both ends of every slider, then all of them at their lowest and highest. With the 3D Builds kernel it compares each one too, and says which range to narrow.
- New: a customiser made by the converter tells people to go back a step when settings don't work together.
- New: `test/convert.py` tests the converter.

## 2026-12-27, third release

On MakerWorld.

- Fixed: the rounded foot of a tab hung out over a plate edge that was already rounded. It now stops there, with a note (#10).
- Fixed: a rounded foot is mitred at square corners, as in 3D Builds.
- Faster: long texts, and parts with many rounded edges, thin places or `offset()` outlines. The slowest test part went from 52 to 5 seconds of computing time, and most slow ones take about half (#4).
- Fixed: picking the outer edge of a plate by a point also rounded the holes drawn in the same sketch (#13).
- Fixed: when one end of a solid ran into another solid, the rounding at its other end could be left out.
- Fixed: a point on an edge that is already gone, or already rounded, now gives a note. 3D Builds takes the nearest other edge there.
- Fixed: an edge that meets one rounded by an earlier step now gives a note. 3D Builds runs the rounding on along the earlier one.
- New: point picks work where the outline runs on into another shape, beside a corner that stays sharp, and with several fillets on one rim (#7).
- New: `split`, and `lip` for lids and boxes that fit together (#8).
- New: `shell` can be open at any flat side, at several faces or at none, and works on a box with a neck (#8).
- Fixed: a hollow behind an inside corner of an outline is sharp, as in 3D Builds. It was drawn round.
- Fixed: `shell` after rounding its open end was drawn wrong. It now gives the error plate, which says to round it afterwards.
- New: an example, a box with a lid that comes from one text (`examples/box_with_lid.part.txt`).
- New: `test/fuzz.py` makes random parts and compares the reader with 3D Builds.

## 2026-12-27, second release

On MakerWorld, now under CC BY.

- Moved to its own repo, under CC BY 4.0.
- Fixed: an edge picked by a point was rounded past a slot that crosses it (#2).
- Fixed: copies kept a rounding that wasn't copied with them (#3).
- Faster: parts with rounded edges and overlapping shapes draw in about half the time or less (#4).
- New: point picks work on outlines made with `round()` too.
- New: point picks on the outline of a rounded plate or pocket, and where a slot crosses a face.

## 2026-12-27, first release

- The reader rebuilt on BOSL2, with threads, tubes, sweeps, lofts, splines, gears, shells and 3D Builds' own typefaces.
