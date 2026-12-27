# CLAUDE.md

Read [README.md](README.md), then [CONTRIBUTING.md](CONTRIBUTING.md): issue, branch, failing part, fix, pull request. Never push to `main`.

- **Turning someone's part into a customiser?** Follow [skill/partdown-to-customiser/SKILL.md](skill/partdown-to-customiser/SKILL.md). The rest of this file is for changing the project itself.
- Main use: design in 3D Builds, publish as a parametric MakerWorld model (`src/partdown2scad.py`). Second: paste a part and print it (`src/PartdownReader.scad`).
- Check with `python3 test/check.py` and `python3 test/convert.py`. Before a release, run `test/scoreboard.py` too. All are plain scripts, so running them is cheap.
- Only add parts you wrote for this project. Keep out other people's designs and the 3D Builds kernel.
- **Plain writing** in the README, docs, changelog, issues, pull requests and release notes. Say what it does and how to use it. No disclaimers. Read public text once more for this before you commit it.
- One editor at a time on the reader.
- MakerWorld listings are published and edited by the maintainer.
