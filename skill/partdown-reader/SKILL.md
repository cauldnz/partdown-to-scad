---
name: partdown-reader
description: Write or rewrite a Partdown part so the Partdown Reader customiser on MakerWorld can draw it. Use when someone wants to print a 3D Builds part through MakerWorld or Bambu Handy, pastes or screenshots a "PARTDOWN READER CAN'T DRAW THIS PART" plate or a "CHECK:" note, or asks what the reader supports.
---

# Partdown Reader

The Partdown Reader is a MakerWorld customiser (one OpenSCAD file, by Cauldnz). The user pastes one
Partdown part into a text box, presses Generate and gets a printable model. It reads a subset of Partdown. Your job
is to hand over a part inside that subset, and to rewrite a part when the reader says it can't draw it.

## Handing a part over

- One part per paste, from `partdown 3` (or `partdown 2`) to the last `}`. No assembly, no `import`, no second file.
- Give it as plain text in one code block, so the user can copy all of it with the copy button. The reader ignores
  any chat text copied along with the part.
- Leave comments out if you can. Line breaks are lost in the text box, so the reader has to work out where a comment ends.
- Keep every `param`: the reader has a second box, `parameters`, where the user types `width = 60 mm, holes = 6`.
- A `row` needs a count of 2 or more in 3D Builds. For a count the user may set to 1, use `grid(center:, count: [1, n], step:)`.
- Say which way up it prints. The reader draws the part as written; it does not turn it for the bed.

## What the reader draws

| Use | Notes |
| --- | --- |
| `param`, `let`, `formula`, sums and functions, units mm cm m inch deg rad | |
| Sketch on `xy`, `xz`, `yz` with an offset, on a flat face, or on a named frame | |
| `rect`, `circle`, `ellipse`, `slot`, `polygon`, `ngon`, `gear`, `stroke`, `path` of `line`, `arc` and `spline` | |
| `+`, `-`, `&`, `move`, `turn`, `mirror`, `offset`, `round`, `repeat`, `spin` on flat shapes | |
| `text` with `font: sans`, `bold`, `serif` or `mono` | Always give a `font:`. Without one it is drawn differently from 3D Builds |
| `extrude` (`down`, `both`, `from`, `to`, `draft`), `revolve`, `rib` | |
| `cut` (`depth`, `both`, `from`, `outside`, `above`, `below`, `axis`, `along`, `loft`) | |
| `loft` | Outlines with the same number of corners, or circles |
| `sweep`, `tube` along points with `bend:`, a spline or a `helix` | |
| `thread` on a round rod or in a round hole | `from:` must be a flat end of that rod or hole |
| `shell(open:, wall:)` | Straight after the first extrude, or a stack of extrudes, before any cut. `open:` takes the ends and flat sides, joined with `+`, or leave it out |
| `lip(box.top, along: hollow, width:, height:)` | On a part made from one extrude, before other features. Narrower than the wall |
| `split(by:, half:)` | |
| `hole` on a face or frame: `depth`, counterbore, countersink, rows, grids, rings | `thread: "M4"` gives a plain hole of the drill size |
| `mirror`, `repeat`, `spin` of features | A copy is rounded only if its fillet is copied too: `repeat(boss + soft, ...)` |
| `fillet(edges(near: [x, y, z]), r)` on the outline of a flat end | Rounds only the stretch the point lies on. Put edges that meet in the same `fillet`, and any `chamfer` they meet before it |
| `fillet`, `chamfer` on `edges(a.top + a.bottom, a.sides)`: where a flat end meets the sides of one extrude, cut or hole | One size per fillet |

## What it can't draw, and what to write instead

| Not read | Write instead |
| --- | --- |
| A fillet where two curved shapes meet, or two sizes on one rim | Leave it out, or build the flare into a `revolve` profile. The reader leaves such an edge sharp and says so |
| `shell` after a cut, a hole or a loft, or after rounding the end that it leaves open | Shell first, then cut or round |
| `offset(face, by:)` | An `extrude` or `cut` from a sketch on that face |
| `fill`, `flange` | A `revolve` for a dome, an `extrude` for a flange |
| `sculpt`, `skin`, `thicken`, lattices, cuts that `wrap`, `import`, a second part's file | No substitute in general: say so |

## When the user sends a plate or a note

The plate reads "PARTDOWN READER CAN'T DRAW THIS PART" and lists lines such as `grip: can't draw spline`: the name
before the colon is the step that failed. A "CHECK:" note beside a drawn part lists what was left as it is, usually
`rounded edge left sharp`.

1. Find each named step in the part and rewrite only those steps, using the table above.
2. Build both versions in 3D Builds and compare them: overall size within 0.1 mm and volume within 1% is the bar the
   reader itself is tested to. Don't hand back a rewrite you haven't built.
3. Give the whole part back in one code block and say in a line or two what changed and by how much.
4. If a step has no honest substitute, don't approximate it silently. Say which feature the reader can't make and
   what the user would lose.

## Worked example

**Edges by a point.** `fillet(edges(near: [15 mm, 25 mm, 0]), 2 mm)` on an upright corner became `corner: 2 mm` on that corner of the
sketch. Same shape, and the reader rounds it.
