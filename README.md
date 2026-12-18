# TRAME Math

An open-source desktop workspace for readable, reproducible calculation reports.
TRAME Math combines Markdown-style writing, physical units and a practical subset
of MATLAB/Octave-style mathematics and programming in editable `.calc` files.

Developed by **Paulo C. Ormonde** for daily structural-engineering work at
**TRAMETOOLS Engenharia e Tecnologia**, the project supports calculation reports,
procedure documentation, research and teaching. Its central value is the technical
content that can be gathered, reviewed and reused.

[Project page](https://trametools/tm) ·
[GitHub](https://github.com/TrameGit/tramemath-app) ·
[LinkedIn](https://www.linkedin.com/in/paulo-ormonde-75354836/) ·
[TRAMETOOLS](https://trametools.com)

The application source is **MIT licensed**. Bundled tools, libraries and fonts
retain their own licences; see [third-party notices](THIRD_PARTY_NOTICES.md).

## Current release: 0.9.1
![Interface](darkmode.png)

- Native Free Pascal/Lazarus Qt5 interface with source and PDF preview side by side.
- Optional editor autocomplete with Tab, and independent dark page preview.
- Unit-aware expressions, scalar functions, vector/matrix arithmetic, slicing,
  logical indexing, conditions, loops, named and captured anonymous functions.
- Plot Editor with 19 2D commands, worksheet-data creation/editing, parameters,
  RGB pickers, style/marker/legend dropdowns and applicable-control validation.
- Optional heading numbering, contents, covers with client fields, portrait/landscape,
  running headers/footers, configurable fonts and editable style profiles.
- Markdown tables and templates with saved column widths; clipboard images with
  filename, width, alignment and caption controls.
- Document-level `@include "part.calc"`, `@symbology` and local `@decimals`, `@sub` and `@nosub` settings.
- SMath and Octave import, read-only code listings and Octave export with SI conversion notes.
- Normal-size equation wrapping and vector/matrix continuation across pages.
- Local PDF generation with Typst, and DOCX/ODT reports with editable equations
  through Pandoc. Office reports are snapshots; recalculation stays in `.calc`.
- An illustrated **34-lesson, example-led tutorial** with executable worksheets.

GNU Octave compatibility takes priority when implementing or changing language semantics. Use the installed Octave as the reference for values, shape, indexing and exported scripts. Run `make test-octave-reductions` in `native` to compare array reductions.

Since 0.8.0-5, `sum`, `mean`, `any` and `all` reduce along the first non-singleton dimension. Use `sum(A(:))` for the global total formerly returned by `sum(A)` on matrices. The engine implements a subset of GNU Octave.
3D plots, tablet sketches and variable-driven parametric drawings are planned
work, not current features. Landscape PDF pages can be used for presentations;
there is no slide-animation or PowerPoint editor.

## Run or install

Use the local Debian package on a compatible amd64 Ubuntu 24.04 / Mint 22 system:

```sh
sudo apt install ./dist/tramemath_0.9.1-1_amd64.deb
tramemath
```

For compatible RPM-based distributions (x86_64, Qt 5.15, glibc ≥ 2.34):

```sh
sudo dnf install ./dist/tramemath-0.9.1-1.x86_64.rpm
```

The RPM contains the tested Debian payload and was verified for package integrity
and extracted file contents. Native installation on a Fedora or openSUSE system
has not yet been validated. See [release notes](RELEASE-0.9.1.md).

Or run the built application in the source tree:

```sh
./native/bin/tramemath
./native/bin/tramemath /path/to/workspace
./native/bin/tramemath /path/to/report.calc
```

The desktop uses Qt 5 Widgets with the Fusion style, Poppler GLib/Cairo and DejaVu fonts.
Typst and Pandoc run as bundled local tools. Python, a browser, Octave, LaTeX and
LibreOffice are not application runtime requirements.

Installed examples are seeded into a writable user workspace, normally
`~/.local/share/tramemath/workspace`. Existing files are preserved. For fresh
lesson revisions after an upgrade, copy `/usr/share/tramemath/docs/tutorial-examples/`
into a new writable folder. Help / F1 opens the packaged offline PDF.

## Learn by example

Start with `native/examples/tutorial/01-first-worksheet.calc`. Each lesson states
its goal, an edit to make and the expected starting behaviour. The companion
sources also live in `native/docs/tutorial-examples/`; `native/docs/manual/index.html`
and `native/docs/lessons.json` build the illustrated guide.

```text
# Inputs
>>
span = 6 % m % Beam span
load = 12 % kN/m % Uniform load
moment = load*span^2/8 % kN*m % Maximum moment
<<
The result is >> moment % kN*m % <<.
```

One percent separator introduces a description; two separate a unit and a
description. `>> hidden` executes without printing a block, while preserving
errors. `>> size 18` changes mathematical and description sizes proportionally.
Plain text, units and source calculations remain reviewable together.

## Build and verify

The default Lazarus project targets Qt5. Keep the local Qt5Pas shared library beside the executable. See [QT5.md](QT5.md) for details.

The project uses Free Pascal 3.2.2 and Lazarus 4.8/LCL Qt5. Install the compiler,
Lazarus LCL sources, Qt5 development packages, qmake, the Qt5 X11Extras runtime, Poppler GLib development/runtime libraries,
LAPACK development library (liblapack-dev), DejaVu fonts and standard Debian packaging tools for your distribution. Keep
`native/bin/typst` and `native/bin/pandoc` beside the application. The source
archive does not contain these third-party executables; their official versions,
sources, licences and checksums are recorded in `native/licenses/`.

```sh
make all                 # native application and CLI
make test                # mathematics, units, programming and FEM regressions
make test-engineering    # numeric values and shapes against GNU Octave + Typst PDFs
make test-engineering-doc # CSV/TSV and project checks
make test-examples       # every nested .calc; normal + substitution PDF/bounds checks
make test-qt5            # light/dark theme and multi-page plot scrolling
make test-layout         # PDF geometry, wrapping and array continuation
make test-office         # editable Office content and container integrity
make test-plot-editor    # requires a display; includes every graph in the gallery
make docs                # offline HTML manual (EN/PT/ES)
make deb                 # application, documentation, examples and bundled tools
make clean               # disposable build/test/cache output; keeps runtime tools
```

Python scripts are developer tests/utilities only. Numerical checks include
independent generalized-eigenproblem residuals. GUI tests isolate their user
state in temporary folders. The example audit works on a temporary copy and
checks original worksheet hashes.

## Contribute

Useful contributions include reproducible bug reports, documented and tested
functions, example worksheets, usability improvements and code. Include a small
`.calc` reproducer and expected behaviour when reporting a calculation or
rendering issue. Keep function descriptions in the comment preceding the function.
Never commit private project data, personal saved profiles or generated caches.

The static project site is in `tm/`, ready to be served from the `/tm` path.
It uses local assets and no framework, backend, analytics or external font/CDN.
The site separates implemented features from planned work and offers the Linux
installer with a SHA-256 checksum. Deploy the locally prepared `tm/downloads/`
folder with the site. Binary installers are release artifacts, excluded from the
source repository; see `tm/README.txt` to prepare them from a source checkout.

## Windows x64 (Qt5)

Use the 0.9.1 setup installer or the portable ZIP from the releases page. Windows source and build notes reside in windows-qt5-test; the folder name is historical. Windows runtime and setup validation still require a Windows VM. Help opens the included offline HTML manual (EN, PT-BR, ES).
