# Third-party notices

The TRAME Math application source is Copyright (c) 2026 Paulo C. Ormonde /
TRAMETOOLS Engenharia e Tecnologia and is licensed under the MIT License in
`LICENSE`. That licence does not replace any third-party licence.

## Compiler, interface and editor

- **Free Pascal**: compiler and runtime by the Free Pascal team. The compiler is
  GPL; the runtime and packages carry their own terms, principally the modified
  LGPL with the Free Pascal linking exception. See the installed `COPYING.FPC`
  and [Free Pascal licensing](https://www.freepascal.org/faq.html#general-license).
- **Lazarus LCL**: native interface components, modified LGPL with a linking
  exception. See [Lazarus licensing](https://www.lazarus-ide.org/page/license).
- **SynEdit**: source editor from Lazarus. The main SynEdit unit offers MPL-1.1
  or GPL-2.0-or-later; other units can have different notices. Preserve the
  upstream per-file notices. See the
  [Lazarus SynEdit sources](https://gitlab.com/freepascal.org/lazarus/lazarus/-/tree/main/components/synedit).

## Typesetting and document conversion

- **Typst**, Apache-2.0: an independent executable used for PDF typesetting.
  Its bundled licence and notice are in `native/licenses/Typst-*`.
  [Source and upstream notices](https://github.com/typst/typst).
- **Pandoc**, GPL-2.0-or-later: an independent executable used for editable
  DOCX and ODT export. Its licence, copyright and dependency notices are in
  `native/licenses/Pandoc-*`.
  [Source](https://github.com/jgm/pandoc),
  [copyright and source availability](https://pandoc.org/copyright.html).

Redistributors of these executables must satisfy their respective licences,
including applicable source and notice requirements. They are not covered by
the TRAME Math MIT licence.

## Linux preview and desktop libraries

The application uses system-installed **Poppler GLib** and **Cairo** for PDF
preview and **Qt 5 Widgets** for the desktop. The application ships the
Lazarus 4.8 Qt5Pas binding (1.2.16). The adapted binding sources and LGPL
terms with linking exception are in `native/qt5pas/` and `COPYING.TXT` there.
The package includes the binding licence as `Qt5Pas-LGPL.txt`.
Consult the installed distribution copyright files for Qt, Poppler and Cairo.

## Fonts

Documents use fonts available to Typst, including **DejaVu** and **New Computer
Modern**. DejaVu retains the Bitstream Vera and DejaVu notices. New Computer
Modern licences depend on the font and release (including the GUST Font License
and, for some newer fonts, GPL terms with font/distribution exceptions).
Preserve the licences distributed with each font; no font is relicensed MIT.
See [DejaVu licence](https://dejavu-fonts.github.io/License.html) and
[New Computer Modern](https://ctan.org/pkg/newcomputermodern).

## Numerical references

GNU Octave is used as an independent compatibility and numerical validation
reference. It is not linked to, bundled with, or required by TRAME Math.
The polynomial QR fitting and root solver are implemented in Pascal in this
project. Native graphs do not require Gnuplot.

The TRAMETOOLS and TRAME Math names and logos identify their respective project
and author. The source licence does not grant an endorsement or trademark right.
