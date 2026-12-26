# CLAUDE.md

Read [README.md](README.md), then [CONTRIBUTING.md](CONTRIBUTING.md): issue, branch, failing part, fix, pull request. Never push to `main`.

- This repo is meant to be public. Keep out other people's parts, the 3D Builds kernel, names from the private scoreboard sets, and anything about the owner's other projects.
- Main use: design in 3D Builds, publish as a parametric MakerWorld model (`src/partdown2scad.py`). Second: paste a part and print it from a phone (`src/PartdownReader.scad`).
- Check with `python3 test/check.py`. Before a release, run `test/scoreboard.py` too. Both are plain scripts, so running them is cheap.
- One editor at a time on the reader.
- The MakerWorld listing (model 3919636) is edited only when the owner says so. Its text and pictures are kept in his `maker-projects` repo.
