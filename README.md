# TrameMath

Native offline calculation worksheets built with Free Pascal/Lazarus, Typst and Pandoc.

Developed by **Paulo C. Ormonde**, TRAMETOOLS Engenharia e Tecnologia, for
engineering calculation reports, procedure documentation, research and teaching.
The central value is the reusable technical content collected in readable `.calc`
worksheets, user functions and examples.

[TRAMETOOLS](https://trametools.com) · [Author](https://trametools.com/sobre.php?lang=pt) ·
[GitHub](https://github.com/TrameGit/tramemath-app)

The application source is licensed under [MIT](LICENSE). Dependencies retain
their own licences; see [third-party notices](THIRD_PARTY_NOTICES.md). The **About**
button provides the project description, author information, links and credits.

## Run

```sh
./native/bin/tramemath
```

The bundled Typst CLI is in `native/bin/typst`; Pandoc 3.14 is in `native/bin/pandoc` for editable DOCX/ODT export. Open a workspace folder containing `.calc` files, or start with the examples in `native/examples/`.

## Build and test

```sh
make all
make test
```

Tested with Free Pascal 3.2.2 and Lazarus 4.8. Requires Lazarus/LCL with
SynEdit, GTK2 development libraries, Poppler GLib, Cairo and DejaVu fonts.

The public source archive excludes the large third-party executables. Obtain
[Typst 0.15.1](https://github.com/typst/typst/releases/tag/v0.15.1) and
[Pandoc 3.14](https://github.com/jgm/pandoc/releases/tag/3.14) from their official
releases (or build their corresponding sources). Copy their Linux amd64
executables to `native/bin/typst` and `native/bin/pandoc`, with executable
permission, before running reports/exports. Retain the upstream notices.
Then `make docs` generates the offline help PDF. The local working copy may
already contain these tools; they are not uploaded as project source.

`python3 native/scripts/export-source.py /tmp/tramemath-source.tar.gz` prepares
an allowlisted source archive and SHA-256 file manifest. The archive contains
program sources, tests, generic functions and tutorial/numerical examples;
it excludes local workspaces, saved user styles, engineering project folders,
installer packages, preview caches and tool binaries. Its only Python use is
this developer utility and optional export inspection tests.

The application does not require Python, JavaScript or a browser.

`make clean` removes compilation intermediates, test binaries and preview/demo caches. It preserves the application executables, the bundled Typst and Pandoc binaries, worksheet sources and assets.

See [native/README.md](native/README.md) for syntax, units, programming, editor options, preview controls and detailed requirements.

## Layout

- `native/src/`: application and calculation engine sources.
- `native/assets/`: application icon sources and embedded resource.
- `native/tramemath.lpi` / `native/tramemath.lpr`: Lazarus project.
- `native/tests/`: regression tests and fixtures.
- `native/examples/`: editable `.calc` examples and their image assets.
- `native/licenses/`: bundled dependency licensing.
- `native/bin/`: Typst, Pandoc and built application executables.

The former Python/web prototype is no longer part of this project.


## Installer and offline help

The existing local Linux Mint 22 / Ubuntu 24.04 amd64 installer is
`dist/tramemath_0.6.1-1_amd64.deb`. Install it using:

```sh
sudo apt install ./dist/tramemath_0.6.1-1_amd64.deb
```

[Complete English tutorial (PDF)](native/docs/TrameMath-Tutorial.pdf)
contains 36 pages and 26 lessons plus shared inputs and covers PDF/DOCX/ODT export, supplied in
`native/docs/tutorial-examples/` and `native/examples/tutorial/`. Help (F1) opens this PDF in the application.
Use `make docs` to rebuild the tutorial and `make deb` to rebuild the installer.
The existing installer and tutorial have not been regenerated for the latest
polynomial/About changes. No binary release is included in the source archive.

## Polynomial calculations

`polyfit`, `polyval`, `polyvalm`, `roots`, `poly`, `polyder`, `polyint`, `conv`,
`deconv`, `compan` and `norm` support polynomial fitting and analysis.
`complex`, `real`, `imag` and `conj` support real and complex root results.
`polyout(p, "x")` displays an editable polynomial equation in reports.
See [the fitting example](native/examples/31-polynomial-fit.calc) for data,
residual comparison, native plots, derivatives, integration and complex roots.

Coefficients are ordered by descending powers. Fitting uses centred/scaled
Householder QR; roots use a Pascal complex solver with convergence checks.
The maximum degree is 64. A fit requires more observations than its degree.
Normalize a dimensional x variable first (for example `x / 1m`); y values and
coefficients can retain their units. Complex arithmetic is supported for the
polynomial operations, not all transcendental or linear-algebra functions.
These are selected Octave-style operations, not a complete Octave runtime.
`polyfit` returns coefficients only; `poly` accepts a root vector; `polyder`
accepts a single coefficient vector. `norm` supports vector p-norms for finite
p >= 1 and real matrix 1/2 norms; string norm options are not implemented.

The example caps the degree at five for six samples. The smallest training
residual selects an interpolant; this does not establish predictive quality.
It compares that curve with a simpler quadratic model. It uses native plots
and does not run the external Gnuplot/file-writing portion of the supplied script.
