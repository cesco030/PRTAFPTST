# PRTAFPTST - packages

**To download the objects save file of a version, use the
[Releases](https://github.com/cesco030/PRTAFPTST/releases) page of the
repository** (the newest: [latest release](https://github.com/cesco030/PRTAFPTST/releases/latest)).

This branch holds everything a build produced, one folder for each version.
Every package was built on PUB400.COM, a public IBM i system, from the sources
of this repository: the commit named in the file `COMMIT` of the folder (it
carries the tag `v<version>`), compiled there by `src/build.sh` in library CESCO2
for IBM i 7.4 and later (`TGTRLS(V7R4M0)`). `build.log` holds the commands of
that build. When a folder arrives here, the workflow of this branch makes the
release of its tag and attaches the objects save file.

| File | What |
|---|---|
| `prtafptst-<version>-objects.savf` | command, programs, printer and display file, image table and help panel group: `RSTOBJ OBJ(*ALL) SAVLIB(CESCO2) ...` (the same file as in the release) |
| `prtafptst-<version>-sources.savf` | the tree of the tagged commit as a save file of stream files |
| `README.md` | what it prints, use cases, install, update, build from the sources |
| `PRTAFPTST-help.html` | the help of the command as a page |
| `LICENSE` | MIT |
| `build.log`, `COMMIT`, `SHA256SUMS` | the commands of the build, the commit it was built from, checksums |

A folder with a file `WITHDRAWN.md` would be a version that must not be
installed; the file says why. None so far.

Download a save file in binary, check it with `sha256sum -c SHA256SUMS`, and
follow the README of the folder.

Offered as it is, without warranty of any kind (MIT licence).
