# CLAUDE.md

Read [README.md](README.md), then [CONTRIBUTING.md](CONTRIBUTING.md): issue, branch, failing part, fix, pull request. Never push to `main`.

- This repo is meant to be public. Keep out other people's parts, the 3D Builds kernel, names from the private scoreboard sets, and anything about the owner's other projects.
- Main use: design in 3D Builds, publish as a parametric MakerWorld model (`src/partdown2scad.py`). Second: paste a part and print it from a phone (`src/PartdownReader.scad`).
- Check with `python3 test/check.py`. Before a release, run `test/scoreboard.py` too. Both are plain scripts, so running them is cheap.
- **No hedging in anything public** (owner's standing rule, 2026-12-27): README, docs, changelog, issues, pull requests, release notes and the listing. No disclaimers, no "not printed yet", no lists of what a test didn't cover. Say what it does and how to use it. Doubts and gaps go to the owner in chat. Read public text once more for this before you commit it.
- One editor at a time on the reader.
- The MakerWorld listing (model 3919636) is edited only when the owner says so. Its text and pictures are kept in his `maker-projects` repo.
