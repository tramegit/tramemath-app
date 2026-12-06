# TRAME Math native application

Version 0.7.0. The repository README is the current project overview and build
reference. The illustrated guide is `docs/TrameMath-Tutorial.pdf`; its 34 guided,
executable lessons are in `docs/tutorial-examples/` and `examples/tutorial/`.

- Project: https://trametools/tm
- Source: https://github.com/TrameGit/tramemath-app
- Author: https://www.linkedin.com/in/paulo-ormonde-75354836/

## Source layout

- `src/mainform.pas`: native workspace, source editor, preview and commands.
- `src/calccore.pas`, `calcprogram.pas`: quantities, expressions and programming.
- `src/calcdoc.pas`, `calcmath.pas`: document and mathematical rendering.
- `src/ploteditordialog.pas`, `ploteditmodel.pas`, `plotworkspace.pas`: Plot Editor,
  source updates, isolated calculation context and background preview jobs.
- `src/calcplot.pas` and `calcplotcommands.inc`: native 2D SVG rendering.
- `src/optionsdialog.pas`, `documentoptions.pas`, `optionstyles.pas`: settings and styles.
- `src/tabledialog.pas`, `tablesyntax.pas`, `tablelibrary.pas`: editable tables/templates.
- `src/officeexport.pas`, `officemarkup.pas`, `officepackage.pas`: editable DOCX/ODT.
- `src/smathimport.pas`: supported SMath conversion and image extraction.
- `assets/`: icons, application resource and the Pandoc structural filter.
- `functions/`, `styles/`, `tables/`: editable bundled resources.
- `tests/`: mathematical, layout, export, fixture and native GUI regressions.

The application and calculation engine are Pascal. Python is used only by some
developer tests and source-archive utilities. The public source archive excludes
third-party executables, private workspaces, personal styles and generated caches.

## Reproduce the guide screenshots

`tests/capturedocgui.lpr` captures actual application forms. Build its `.lpi` with
Lazarus GTK2. Supply a copied tutorial workspace, `TRAMEMATH_DOC_SHOTS`, an isolated
`TRAMEMATH_STATE_FILE` and `TRAMEMATH_USER_STYLES`; run it with the copied
`21-document-options.calc`. It never saves over the worksheet or a user profile.

The installed program uses a writable XDG user workspace. Seeding adds missing
resources and preserves existing files. After an upgrade, fresh lesson originals
are available under `/usr/share/tramemath/docs/tutorial-examples/`.

## Build/test shortcuts

From the repository root use `make all`, `make test`, `make test-examples`,
`make test-layout`, `make test-office`, `make test-plot-editor`, `make docs` and
`make deb`. GUI tests require a display. `make clean` removes compiler/test output
and inactive preview caches while retaining the application and bundled tools.
