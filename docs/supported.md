# What the reader draws

It reads Partdown 2 and 3, one part at a time.

| Partdown | |
| --- | --- |
| `param`, `let`, `formula`, sums and functions, units mm, cm, m, inch, deg, rad | yes |
| Sketches on `xy`, `xz`, `yz` with an offset, on a face, a face picked with `near`, the end of a loft, sweep or tube, or a named frame | yes |
| `rect`, `circle`, `ellipse`, `slot`, `polygon`, `ngon`, `gear` (also `inside:`, `arcs:`, `shift:`), `stroke` along points or a path | yes |
| `path` of `line`, `arc` and `spline` | yes |
| `+`, `-`, `&`, `move`, `turn`, `mirror`, `offset`, `round`, `repeat`, `spin` on flat shapes | yes |
| `text` with `font: sans, bold, serif` or `mono` | yes, exactly: 3D Builds uses Poppins Medium and Bold, Lora SemiBold and Geist Mono SemiBold, and MakerWorld has all four |
| `text` without `font:` (a thin line in 3D Builds) | drawn in print letters, with a note |
| `extrude` with `down`, `both`, `from`, `to`, `draft` | yes |
| `cut` with `depth`, `both`, `from`, `outside`, `above`, `below`, `axis`, `along`, `loft` | yes |
| `revolve`, whole or part turns | yes |
| `loft` of 2 or more outlines with the same number of corners, or circles | yes; round a bend: no |
| `sweep` and `tube` along points with `bend:`, a spline, a closed path or a `helix` | yes |
| `thread` on a rod or in a hole, `pitch, length, depth, angle, root, hand` | yes. With no shoulder at its far end a thread may start at another angle than in 3D Builds |
| `shell` straight after an extrude, or a stack of them (a box with a neck), open at either end, at flat sides, at several faces or at none | yes, with `except:` for the closed ends and `inside: round`. Beside a curve, an inside corner gets a note: add `inside: round` |
| `lip` on a flat end, along the sides or along a shell, raised or cut in | yes, on a part made from one extrude |
| `split` with `half: 0` or `1` | yes |
| `rib([p, q], on:, thickness:)` | yes |
| `hole` on a face or a frame, with `depth`, `point`, `draft`, counterbore, countersink, rows, grids and rings of points | yes |
| `thread: "M4"` on a hole | plain hole of the drill size, with a note |
| `mirror`, `repeat`, `spin` of features | yes. As in 3D Builds, a copy is rounded only if you copy its fillet too: `repeat(boss + soft, ...)` |
| `fillet` and `chamfer` where a flat end meets the sides of an extrude, a cut or a hole; single straight edges; `vertical` | yes, as true slopes (a round is six flats) |
| `fillet` and `chamfer` on an edge picked by `near:` a point, on the outline of a flat end or where a slot crosses a flat face | yes, only the stretch that the point lies on |
| A rounded foot that reaches an edge that is already rounded | stops at that edge, with a note |
| An edge that meets one rounded by an earlier step | drawn up to that edge, with a note. Put both edges in one `fillet`, or the `chamfer` before the `fillet`, and it's right |
| Rounding where two curved shapes meet, or two sizes on one rim | left sharp, with a note |
| `offset`, `move`, `delete` of faces, `sculpt`, `import`, `fill`, `flange`, `skin`, lattices, cuts that `wrap` | error plate |
| Assemblies, and parts that use another file | error plate |

## What to write instead

| Not read | Write instead |
| --- | --- |
| A fillet where two curved shapes meet, or two sizes on one rim | Leave it out, or build the flare into a `revolve` profile. The reader leaves such an edge sharp and says so |
| `shell` after a cut, a hole or a loft | Shell first, then cut. Or cut the inside out with its own sketch |
| `shell` after rounding the end that it leaves open | Shell first, then round |
| `lip` on a part with several extrudes, an open side or rounded edges | Write the `lip` before the other features, or use `extrude` and `cut` |
| `offset(face, by:)` | An `extrude` or `cut` from a sketch on that face |
| `fill`, `flange` | A `revolve` for a dome, an `extrude` for a flange |
| `sculpt`, `skin`, `thicken`, lattices, cuts that `wrap`, `import`, a second part's file | No substitute in general: say so |

## Limits worth knowing

- A round is drawn as six flats, under 1% of its radius away from a true round.
- MakerWorld's text box turns line breaks into spaces, so the reader works out where each comment ends. A comment that itself reads like Partdown can fool it. Leave comments out if you can.
- MakerWorld prints a customised model with the customiser's own print settings, not a print profile's.
- Partdown is still changing, so newer text may need a change here.
