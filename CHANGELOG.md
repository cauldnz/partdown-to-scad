# Changelog

## Unreleased

- Fixed: the rounded foot of a tab hung out over a plate edge that was already rounded. It now stops there, with a note (#10).
- Fixed: a rounded foot is mitred at square corners, as in 3D Builds.
- Faster: long texts, and parts with many rounded edges, thin places or `offset()` outlines. The slowest test part went from 52 to 5 seconds of computing time, and most slow ones take about half (#4).

## 2026-12-27, second release

On MakerWorld (private listing), now under CC BY.

- Moved to its own repo, under CC BY 4.0.
- Fixed: an edge picked by a point was rounded past a slot that crosses it (#2).
- Fixed: copies kept a rounding that wasn't copied with them (#3).
- Faster: parts with rounded edges and overlapping shapes draw in about half the time or less (#4).
- New: point picks work on outlines made with `round()` too.
- New: point picks on the outline of a rounded plate or pocket, and where a slot crosses a face.

## 2026-12-27, first release

- On MakerWorld (private listing): the reader rebuilt on BOSL2, with threads, tubes, sweeps, lofts, splines, gears, shells and 3D Builds' own typefaces.
