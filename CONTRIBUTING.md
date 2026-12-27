# Contributing

## How changes happen

1. **Start with an issue.** For a part that draws wrong, attach the smallest Partdown that shows it.
2. **Work on a branch** named for the issue, such as `12-slot-rounding`. Nothing is pushed straight to `main`.
3. **Add the failing part first**, to `test/parts`, then the fix. Use a part you wrote yourself, not someone else's design.
4. **Open a pull request** that says what was wrong, what changed and how it was checked. Write `Fixes #12` in it. One subject per pull request.
5. **Merge when the check passes.** Changes to the reader also need a scoreboard run ([docs/testing.md](docs/testing.md)), with the result in the pull request.
6. **Note it in `CHANGELOG.md`** under `## Unreleased`, at the top. Add that heading if it isn't there.

## Rules for the reader

- Never draw something wrong quietly. If a case isn't certain, leave the edge sharp with a note, or draw the plate.
- Look in BOSL2 before writing geometry by hand. MakerWorld has version 2.0.716.
- `src/PartdownReader.scad` stays one file, because that's what MakerWorld takes.
- When support changes, update `docs/supported.md` and `skill/partdown-reader/SKILL.md` together.
- When the converter changes, update `docs/publish-a-customiser.md` and `skill/partdown-to-customiser/SKILL.md` together, and run `test/convert.py`.
- MakerWorld is slower or faster than your computer depending on the part, so time big changes there before a release.

## Releases

Every release has a number, such as 1.4.2.

| Goes up | When |
| --- | --- |
| The last number | Fixes and speed. Parts that drew right still draw the same |
| The middle number | Something new can be drawn, or there's a new option |
| The first number | A part, a parameter or a customiser that worked before needs a change |

1. In a pull request, change `READER_VERSION` in `src/PartdownReader.scad`, and rename `## Unreleased` in `CHANGELOG.md` to the number and the date.
2. Merge it. `release.yml` tags the commit and makes the GitHub release, with the changelog's words and the reader attached.
3. The maintainer puts that same reader on MakerWorld, and the number and what's new at the end of the listing's description.

`test/convert.py` fails if the two numbers don't match.
