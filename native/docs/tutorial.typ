#set document(title: "TrameMath — Complete Offline Tutorial", author: "TrameMath")
#set page(paper: "a4", margin: (top: 19mm, bottom: 19mm, x: 19mm), numbering: "1", footer: context [#text(size: 8pt, fill: rgb("#667788"))[TrameMath 0.6.1 · Offline tutorial] #h(1fr) #counter(page).display("1")])
#set text(font: "DejaVu Sans", size: 9.4pt, lang: "en", fill: rgb("#203547"))
#set par(leading: 0.65em, spacing: 0.75em)
#set heading(numbering: "1.1")
#show heading.where(level: 1): set text(size: 19pt, fill: rgb("#145b8c"))
#show heading.where(level: 2): set text(size: 12.5pt, fill: rgb("#145b8c"))
#show link: it => text(fill: rgb("#145b8c"), underline(it))
#show raw.where(block: true): it => block(width: 100%, breakable: true, fill: rgb("#f2f5f8"), inset: 9pt, radius: 3pt, above: 8pt, below: 8pt)[#text(font: "DejaVu Sans Mono", size: 7.8pt, fill: rgb("#18374d"), it)]
#let lesson(name) = raw(read("tutorial-examples/" + name), lang: "text", block: true)
#let note(body) = block(width: 100%, inset: 10pt, stroke: (left: 2pt + rgb("#267a67")), fill: rgb("#f0f7f4"))[#body]
#let reference(rows) = table(columns: (1fr, 2fr), inset: 6pt, stroke: 0.4pt + rgb("#d4dce3"), ..rows)
#align(center)[
 #v(8mm)
 #image("../assets/tramemath.png", width: 34mm)
 #v(7mm)
 #text(size: 32pt, weight: "bold", fill: rgb("#145b8c"))[TrameMath]
 #v(3mm)
 #text(size: 19pt)[Complete Offline Tutorial]
 #v(5mm)
 #text(size: 12pt)[Engineering worksheets in plain text]
 #v(2mm)
 #text(size: 10pt)[Version 0.6.1 · Linux amd64 · 4 December 2026]
 #v(10mm)
]
This guide takes you from a first worksheet to unit-aware programming, matrix calculations and publication-quality PDF reports. Every lesson is supplied as an editable `.calc` file. Recalculate the examples with the application.

The application and this tutorial work offline. Calculations use Pascal; Typst produces the PDF report and vector plots. Bundled Pandoc exports DOCX and ODT with editable equations. Open *Help* or press *F1* to return to this PDF at any time.

#note[Start with Chapter 3. Open `01-first-worksheet.calc`, change a length, inspect the result, then save and export. Later chapters build on the same source format.]
#v(6mm)
Examples: `examples/tutorial/` and `docs/tutorial-examples/` in the source project. In an installed copy, the first launch creates a writable `tramemath/workspace/tutorial` folder under your XDG data directory, normally `~/.local/share`.
#pagebreak()
#outline(title: [Contents], indent: auto, depth: 2)
#pagebreak()
= Install, launch and locate your files
== Install the Debian package
The supplied package targets Linux Mint 22 / Ubuntu 24.04 compatible amd64 systems. Open it with the system package installer, or run:
```sh
sudo apt install ./tramemath_0.6.1-1_amd64.deb
```
APT resolves missing system dependencies if repositories are available. Once installed, TrameMath does not use network services. Start it from the applications menu or with `tramemath`. A default PDF viewer is used by Help; it is separate from the worksheet preview.

The package includes the Pascal application, bundled Typst and Pandoc CLIs, this PDF, the icon, examples, a calculation-file association and `calccli` (available as `tramemath-cli`). No Python, JavaScript, browser, Octave, LaTeX or LibreOffice installation is required to export. Word or LibreOffice Writer can open and edit the exported documents.

== First launch and source-project use
The installed application copies bundled examples to a writable user workspace, leaving existing user files unchanged. This allows preview caches and edited examples to be saved without administrator privileges. Use *Folder* or the path field to choose your own project directory.

In the source checkout, run:
```sh
./native/bin/tramemath
./native/bin/tramemath /path/to/workspace
./native/bin/tramemath /path/to/model.calc
```
Each worksheet is a UTF-8 plain-text `.calc` file. Consecutive prose lines in the editor are rendered on separate lines; a blank source line starts a new paragraph. Mathematics inside prose, such as `The area is >> 2m*2m % m^2 % <<.`, remains inline and wraps with the sentence only when space runs out. A standalone calculation block still uses display equations. Keep related `.calc`, PNG and SVG files together in a project folder. Save included files before rendering the main document: includes are read from disk.

== Updating and removing the package
Install a new local package with the same APT command. Remove the application with `sudo apt remove tramemath`. User workspaces are outside the package and are not deleted by removal.

#pagebreak()
= Interface and everyday workflow
#grid(columns: (1fr, 2fr, 2fr), gutter: 6pt,
 block(inset: 9pt, fill: rgb("#edf3f7"), width: 100%)[*Files*#linebreak()Workspace tree#v(5pt)*Functions*#linebreak()Search and categories],
 block(inset: 9pt, fill: rgb("#edf3f7"), width: 100%)[*Source editor*#linebreak()UTF-8 plain text#v(5pt)Syntax colors, zoom and line numbers],
 block(inset: 9pt, fill: rgb("#edf3f7"), width: 100%)[*PDF preview*#linebreak()Page and zoom controls#v(5pt)Portrait / Landscape],
)
The workspace tree is on the left, the source editor is in the middle, and the paginated preview is on the right. The command strip groups document, image/plot, render/export and help actions. It adapts to the window width.

== Main commands
#reference((
 [*Command*], [*Action*],
 [Folder / New .calc], [Choose a workspace or create a calculation there.],
 [Options], [Edit cover fields and language; configure page layout, running text and fonts.],
 [Save / Save as], [Save in place; create a portable copy in another folder.],
 [Table / Paste Image / Image Size], [Edit tables, save a clipboard image or adjust image width.],
 [Plot Settings], [Edit graph titles, axes, grid and per-series appearance.],
 [Render / Export…], [Recalculate; choose PDF…, Word (DOCX)… or OpenDocument (ODT)….],
 [Help / Close], [Open this tutorial; close the application with unsaved-edit protection.],
))
A star beside the filename marks unsaved edits. The status line reports modified, rendering, ready or error states. With *Auto calculate* enabled (the default), rendering starts after a short typing pause. Turn it off to make several edits before choosing Render. Saving the source and exporting the PDF are separate operations.

== Editor and preview controls
*Source* controls change font size from 6–40 pt; Reset returns to 11 pt. Ctrl+mouse-wheel changes that same size. *Line numbers* toggles the gutter. *Editor dark mode* affects only the editor, while variable descriptions remain green. Loops, functions, conditionals and hidden areas have a subtle background that adapts to the editor theme. These affect only the editor display; report typography is configured with Options or a sized mathematical block.

Preview *−*, *+* and a percentage set magnification; *Fit Width* and *Fit Page* adapt to the pane. *Single page* shows only the chosen page. Ctrl+mouse-wheel over the preview changes its zoom. The page number and previous/next buttons keep your calculation in view after rendering; Ctrl+Up / Ctrl+Down moves one page. If a requested page temporarily disappears, the last available page is shown and the original choice is restored when it returns. Opening a different file resets the requested page to 1.

Preview quality offers *Draft* (72 dpi), *Standard* (96 dpi, default) and *High* (144 dpi). Only visible pages are rasterized; higher zoom requests more detail, up to 288 dpi. The PDF remains the source of the preview, with no HTML conversion. These controls do not reduce exported PDF quality. A failed render retains the previous preview with an error status; successful rendering is required before exporting a current PDF. DOCX/ODT export calculates independently from the current editor.

The application restores the last workspace/document, window and pane sizes, editor options, preview quality, zoom and selected page on the next launch. Preferences are saved under `~/.config/tramemath/state.ini` (or XDG_CONFIG_HOME), separately from document formatting.

#pagebreak()
= Your first worksheet
Open the first lesson, replace `4` with `5`, and pause. The area changes from 12 to 15 square metres. Press Ctrl+S to save; use Export… → PDF… to save the report independently. Choose Word (DOCX)… or OpenDocument (ODT)… when the recipient needs editable equations and tables.
#lesson("01-first-worksheet.calc")
`>>` and `<<` delimit a multiline calculation block. The same delimiters can appear within prose for a single inline calculation. Definitions execute in reading order and remain available to later blocks and inline calculations.

#note[Exactly one percent sign means “description”. To supply a unit, use two percent separators, including a trailing separator when the description is empty.]
#reference((
 [`a = 200 % bags of flour`], [Value plus description.],
 [`L = 200 % cm % Length`], [Value, unit and description.],
 [`L % m %`], [Display an existing quantity in metres.],
 [`b = a*2 % % Double value`], [An empty unit field with a description.],
 [`x = 3;`], [Calculate and store, suppressing report output.],
))
A dimensionless expression with an explicit unit receives that unit. An already dimensional expression is converted only to a compatible requested unit. A literal definition is concise; a calculated definition retains the expression and result.

#pagebreak()
= Structure a report and include shared files
Front matter begins on the first line between `---` delimiters. The first Options tab, Document, edits title, subtitle, author, date, project, company, client, revision, cover-image, client-image and language. Options edits page and font properties. Apply is undoable and Cancel preserves the source; unknown extension fields and comments are kept.

Headings use one to six `#` characters. They are automatically numbered. `@summary` inserts the table of contents (`@contents` is also accepted). Add a space and a custom title, such as `@summary Project contents`. Without a custom title, language en, pt or es chooses Contents, Sumário or Índice. The main metadata title is unnumbered. Paragraphs, bold, italic, inline code, simple bullet and numbered lists, links and local images follow the supported Markdown subset.
#lesson("02-documents-and-includes.calc")
The included file is:
#lesson("data.calc")
An include occupies its own line and names a `.calc` file in the *same folder*. Its contents are rendered at that point and its definitions join the current context. Metadata in included files does not create another title block. Cycles and excessive nesting are rejected.

Supported Markdown includes headings, paragraphs, inline emphasis/code, basic lists, links, images and tables. Nested lists, general fenced code blocks and raw HTML are not worksheet syntax. Links in the report are blue, italic and underlined. Rendering a link needs no internet connection; opening an external destination may.

#pagebreak()
= Units, equations and mathematical notation
#lesson("03-units-and-symbols.calc")
The factor `k` is 1.3: `d/100cm` means `d/(100 cm)`, so compatible lengths cancel. `sigma_adm` is 5 MPa. A quantity such as `2m^2` means 2 square metres, while `(2m)^2` means 4 square metres.

With *Show numerical substitution before the result* checked, the report shows expression, values substituted and result. Substitution captures values before reassignment, so `a=a+1` uses the old `a`. Descriptions sit above block formulas. Fractions, powers and square roots use display mathematics; derivation stages wrap only when space is insufficient.

== Supported physical units
#reference((
 [*Dimension / derived unit*], [*Names*],
 [Mass], [`kg`, `g`, `mg`, `tonne`],
 [Length], [`m`, `cm`, `mm`, `km`, `um`],
 [Time], [`s`, `sec`, `min`, `h`, `hr`, `day`],
 [Force], [`N`, `kN`, `MN`, `daN`],
 [Pressure / modulus], [`Pa`, `kPa`, `MPa`, `GPa`, `bar`, `mbar`, `atm`],
 [Other derived units], [`J`, `kJ`, `MJ`, `W`, `kW`, `MW`, `Hz`, `rad`],
))
Compose units with multiplication, division and powers: `kN*m`, `m^4`, `m/s^2`. The dimension system tracks mass, length and time. Unit symbols and `pi` are reserved; identifiers are case-sensitive. Exact dimensionless zero can adopt a compatible physical dimension for operations such as `force > 0`.

== Subscripts and Greek letters
The first internal underscore separates the base from the complete subscript: `A_min`, `F_1`, `sigma_adm`, `theta_1`. Word subscripts are upright; numeric, single-letter and Greek subscripts keep their mathematical form. Additional underscores in a suffix remain literal. Powers and function names can also have subscripts.

Use portable ASCII names in source: `alpha`, `beta`, `gamma`, `delta`, `epsilon`, `zeta`, `eta`, `theta`, `iota`, `kappa`, `lambda`, `mu`, `nu`, `xi`, `omicron`, `pi`, `rho`, `sigma`, `tau`, `upsilon`, `phi`, `chi`, `psi`, `omega`. Capitalize the first letter for uppercase forms, such as `Delta` or `Omega`. Variants are `varepsilon`, `vartheta`, `varphi`, `varrho`, `varsigma`. These names change appearance, not evaluation: define the variables first, except the reserved constant `pi`. `psi` is reserved for pressure; use `psi_angle` to obtain a Greek base with a subscript.

`F_1` is an independent name; `F(1)` indexes an array. Unicode Greek text may be entered directly in plot labels and prose, but Unicode/backslash variable names are not calculation syntax.

#pagebreak()
= Scalar functions and reductions
#lesson("04-functions-and-reductions.calc")
`sqrt` and `abs` preserve the appropriate physical dimensions. Exponential/logarithmic and angle functions require dimensionless arguments. `atan2` / `atan2d` accept two quantities with matching dimensions. Small floating-point residuals near zero are normal; `round` follows Free Pascal's tie behavior.

`min` / `max` accept comma-separated values and arrays. `sum` / `mean` take one vector or matrix. All four reduce *all entries* to a scalar, including matrices, rather than returning Matlab-style per-column reductions. `sum([])` is zero; a unit-labelled empty array keeps its dimension. `mean([])` and empty min/max are errors.

#pagebreak()
= Vectors and matrices
#lesson("05-vectors-and-matrices.calc")
Spaces or commas separate columns; semicolons separate rows. Rows must have equal lengths and entries must have compatible dimensions. `[1 -2]` has two entries; `[1 - 2]` contains one subtraction. Parenthesize complex entries when necessary. Ranges and row-vector concatenation such as `[1:3 5]` are supported; nested matrix blocks are not.

`+` / `-` accept equal shapes or a scalar. `*` is matrix multiplication or scalar scaling; use `.*` for entry-by-entry multiplication. `/` performs scalar or square-matrix right division; `\` solves a square invertible system. `^` is an integer square-matrix power, including zero and negative powers. `./`, `.\`, `.^` are entry-by-entry operations. Both transposes are identical for the supported real values: `'`, `.'`, `transpose`.

`start:stop`, `start:step:stop` and `linspace` produce row vectors. Physical colon ranges need an explicit compatible step, as in the final example. `size`, `length`, `numel` inspect shape. Single-argument scalar math functions also act on arrays. Rectangular least-squares division, complex values and implicit matrix expansion are not implemented.

#pagebreak()
= Indices, slices and assignment
#lesson("06-indexing-and-slicing.calc")
Indices start at 1. A single numeric index follows *column-major* order: for the displayed matrix, `A(2:5)` is `[4 7 2 5]`. With one selector, `end` is the final linear position; with two selectors, it is the last row or column of that slot. Nested index expressions have their own bounds.

A vector slice preserves the source vector's orientation when selected by a vector. `A(:,1)` is a column; `A(1,:)` is a row; `A(:)` is always a column. Matrix selection by one numeric index array follows that index array's shape. Empty selections preserve units.

Assignments accept a scalar, broadcast to the selection, or matching array data. Two selectors require matching rows and columns; linear assignments match element count and consume values in column order. Repeated indices receive the last assigned value. Copying an array and changing the copy does not change the original. Bounds, shape and units are validated before writing. Deleting entries and growing arrays by out-of-range assignment are not supported.

#pagebreak()
= Logical indexing and conditions
#lesson("07-logical-masks.calc")
Comparisons `==`, `~=`, `!=`, `<`, `<=`, `>` and `>=` produce dimensionless logical masks. They accept equal-sized arrays or a scalar and check physical dimensions. The example `A(A>10kN)` returns `[30;20;40] kN`, following column order.

Combine masks with `&`, `|`, `~` or `!`. `&&` and `||` retain *scalar short-circuit* behavior; use `any` or `all` for array conditions. `any([])` is false and `all([])` is true. `sum(mask)` counts true entries and `mean(mask)` gives their fraction.

`[true false true]` is logical; `[1 0 1]` is numeric indexing and its zero is invalid. Use `logical(...)` to convert numeric data to a mask. Result displays use 1/0 while retaining logical type internally. Arithmetic produces numeric quantities.

When both source and mask are vectors, selection preserves source orientation. Matrix logical selection returns a column. Masks may also select rows/columns beside `:` or numeric indices. A short mask selects its true positions; extra false entries are harmless, but an out-of-bounds true entry is rejected. All-false masks produce typed empty selections. Logical assignment uses the same unit and size rules as other slices.

#pagebreak()
= Programming with quantities
#lesson("08-programming.calc")
Use one statement per source line inside calculation blocks. `if` / `elseif` / `else`, `for`, `while`, `break`, `continue` and `return` are supported. Generic `end` and the explicit `endif`, `endfor`, `endwhile`, `endfunction` forms close blocks.

For loops use `start:stop` or `start:step:stop`; dimensional endpoints require an explicit dimensional step. Conditions are scalar and dimensionless. Comparisons between quantities require compatible units. A trailing semicolon suppresses result output; a line beginning with `%` is a comment. A trailing percent field remains worksheet metadata, not an Octave comment.

`disp` accepts a numerical expression or a single quoted text literal. Single and double quotes are accepted, and a doubled matching quote escapes itself. General string variables, multiple statements per line, `switch`, `try/catch`, `global`, shell execution and general `.m` compatibility are outside this subset.

#pagebreak()
= Functions and captured expressions
#lesson("09-user-functions.calc")
Named functions have one output and local variables; pass quantities explicitly as arguments. Define a function before use. Function definitions remain available in later blocks and includes. `return` exits a function early.

Anonymous functions use `name = @(arguments) expression`, with the normal optional unit/description fields. They capture current quantity values when defined: changing `factor` afterwards does not change the captured two in this lesson. Multiple comma-separated parameters are allowed.

User functions first receive whole arrays, allowing slices and reductions. If a scalar-only operation prevents evaluation, a single-array-argument function falls back to evaluation per entry. For clear vector formulas, prefer explicit `.*`, `./` and `.^` where entry-by-entry operations are intended.

#pagebreak()
= Plotting and graphical properties
#lesson("10-plotting.calc")
Supported forms are `plot(y)`, `plot(x,y)`, `plot(f)` and `plot(f,[start stop])`, with line specifications or name/value options. Function plots sample 201 positions; the default interval is −10 to 10. Intervals can carry units. `hold on` combines series; `hold off` lets the next plot start a new graph. `line` adds an overlay with `xdata` and `ydata`.

Options are `color`, `linewidth` (positive, at most 20) and `linestyle`. Colors: blue/b, red/r, green/g, black/k, magenta/m, cyan/c, yellow/y. Styles: solid `-`, dashed `--`, dotted `:`, dash-dot `-.`; short colors can prefix styles (`r--`). `grid on/off`, `title`, `xlabel`, `ylabel` configure the active graph in the same calculation block.

All series on a graph require compatible axis dimensions. Directly named arrays use their declared display unit; other expressions default to SI. Default labels express the scale in SI; explicit labels remain authored text. Plots are SVG embedded in the report and exported as vector graphics. Legends, markers, fixed axis limits, subplots and 3D graphics are not available.

== Plot Settings dialog
Put the cursor near a plot/line command, then choose Plot Settings. Select the graph and series to edit. Set Title, X-axis label, Y-axis label, Show grid, Color, Line style and Line width. Data expressions are read-only; add/change data and hold structure in the source editor.

Apply writes ordinary source commands and refreshes the report. Edits survive switching graph/series inside the dialog. Cancel leaves the editor untouched; one Undo restores the complete change and Redo reapplies it. Ctrl+S saves the properties in `.calc`. Quotes, commas and percent signs in labels are preserved safely. Width expressions are checked in document context during rendering.

#pagebreak()
= Images, links and file management
#lesson("11-images-and-links.calc")
Image widths accept percentages up to 100% or positive `mm`, `cm`, `in`, `pt`. Default width is 85%. Only width is set, preserving aspect ratio. Local references must stay within the opened document's working folder or its subfolders. The file tree displays PNG and calculation files; SVG can also be referenced by the document.

== Clipboard images and Image Size
Copy an image, place the cursor in the editor and click Paste Image. Edit the suggested PNG filename, then accept. The PNG is saved next to the current calculation and its reference replaces the selection or is inserted at the cursor. Cancel creates no file. Deleting the source reference does not delete the image file. Image Size finds the reference at the cursor, or the single image on the current line; Apply changes source and supports Undo/Redo.

== One-row file controls and context menu
The tree's single icon row provides Up, Refresh, Open, Rename, Include, Delete, Create new folder and Import. Hover for an English hint. Right-click files, folders or empty tree space for the applicable operations. Root rename/delete are disabled; Include is for files, and folder deletion is limited to empty folders, including no hidden contents.

Create new folder targets the selected directory or selected file's parent. Import copies a `.png` or `.calc` from another location, preserving the original. Choose a destination filename; collisions get numbered suggestions and never overwrite existing entries. Cancel creates nothing. Importing does not automatically open or include a file: choose that action afterwards. References/dependencies can be imported separately. Save as instead copies a worksheet together with referenced assets and included calculations.

Rename updates matching references in the current editor. Renaming a folder containing the open document updates its save path while preserving edits. Other documents are not rewritten by an ordinary tree rename. Refresh and Save preserve selection/expanded folders where possible. File deletion asks for confirmation; references remain in source so you can repair or remove them deliberately.

#pagebreak()
= Complete engineering worksheet
#lesson("12-beam-study.calc")
Expected highlights: maximum moment 54 kN·m; displacement about 12.65625 mm; service limit 24 mm. The conditional prints the OK message. The graph uses metre positions and kN·m moments, with a red vertical reference at midspan.

This combines readable metadata, a contents list, physical definitions, equations, numerical substitution, a decision and vector plotting. Change a load, modulus or span and inspect both formulas and plot. Review inputs, assumptions, units and results independently for your actual engineering use. Choose Single page and a target page while tuning a specific calculation; your page choice is retained when the report updates.

#pagebreak()
= Complete scalar-function reference
The following calls demonstrate the radian family, degree family, inverse functions, conversions, logarithm aliases and logical comparison spellings. Angles used in the first family are radians; functions with a final `d` use decimal degrees.
#lesson("13-function-reference.calc")
#pagebreak()
= Imperial and metric technical units
The calculation engine stores quantities in SI using mass, length and time dimensions. MKS (metre–kilogram–second) is already supported by `m`, `kg` and `s`. Metric technical units add kilogram-force, tonne-force and technical mass; imperial / US customary units can be mixed with them in the same formula.

#reference((
 [*Quantity*], [*Additional names*],
 [Length], [`in` / `inch`, `ft`, `yd`, `mi`, `mil` / `thou`],
 [Mass], [`lb` / `lbm`, `oz`, `slug`, `ton_us`, `ton_uk`],
 [Metric technical mass], [`utm` / `hyl`],
 [Metric technical force], [`gf`, `kgf`, `tf` / `tonf`],
 [Imperial force], [`lbf`, `ozf`, `kip` / `klbf`],
 [Imperial pressure], [`psi`, `ksi`, `psf`, `ksf`],
 [Energy / moment], [`ftlbf`, `inlbf`; also compose `kip*ft` or `kgf*m`],
 [Power], [`hp` (mechanical horsepower), `cv` (metric horsepower)],
))
`lb` and `kg` are mass. `lbf`, `kgf` and `tf` are force. One `kip` is 1000 lbf; one `tf` is 1000 kgf. At standard gravity, 1 kgf equals 9.80665 N and 1 lbf equals 4.4482216152605 N. One technical mass unit (`utm`) equals `kgf*s^2/m`, or 9.80665 kg.

The international inch is 0.0254 m and the foot is 0.3048 m. `tonne` is 1000 kg; `ton_us` is 2000 lb and `ton_uk` is 2240 lb. These explicit ton names avoid ambiguous conversions. Existing engineering variable names `t` and `L` remain available. Unit names are case-sensitive and reserved. Temperature units and automatic arbitrary prefixes are not implemented.

All listed units work in expressions, output-unit fields, descriptions, arrays, slices, functions, plots and the SMath importer. Build compound units with `*`, `/` and `^`, for example `kgf/cm^2`, `tf/m^2`, `lb/ft^3`, `lbf/ft^3`, `kip*ft` and `in^4`. Mass density and force per volume retain different physical dimensions.

The definitions follow #link("https://www.nist.gov/pml/special-publication-811/nist-guide-si-appendix-b-conversion-factors")[NIST SP 811 conversion references]; derived factors use the base definitions without intermediate rounding.

#pagebreak()
#lesson("16-text-and-unit-systems.calc")

#pagebreak()
= SMath import, result precision and page layout
== Import a SMath worksheet
Click the *Import* icon in the file tree (or press Ctrl+I while the tree has focus). Choose a `.sm` file with Browse. The dialog suggests a `.calc` destination name; change it if needed, then click *Import*. The new file appears in the tree. Open it with the Open icon or Enter.

The importer reads SMath XML and translates scalar definitions, mathematical operators, supported functions, physical units, descriptions, nested worksheet areas and conditional branches. Reading order follows the regions' positions; supported forward dependencies are reordered when needed, with a conversion note. Greek letters and dotted variable names are mapped to valid calculation identifiers; the generated worksheet lists changed names. Unit names used as variable identifiers are renamed to avoid conflicts. SMath's decimal-place setting is imported when applicable.

Text-valued conditional variables use numeric identifiers internally. When their original value is displayed, generated conditional `disp` commands preserve the messages. These numeric identifiers are not physical calculation results. Original text and descriptions retain their language.

The conversion is checked by the calculation engine before the destination is created. The original `.sm` file is preserved and existing destinations are never overwritten. Unsupported functions, plugin regions, units or definition forms produce an error with the region position. They are not silently omitted. Supported embedded PNG images and array definitions are also converted. This is a calculation importer, not full SMath plugin compatibility. Symbolic commands, unsupported plugins and general custom function definitions can still require manual adaptation.

For repeatable command-line conversion:
```sh
tramemath-cli --import-smath source.sm destination.calc
```
Try `15-smath-source.sm` in the tutorial folder. It converts a beam calculation to a moment of 54.000 kN*m and preserves its conditional status message. `15-smath-imported.calc` is the generated result. In the source project, the regression fixture `tests/fixtures/cantoneira-simples.sm` also reproduces the original resistance of approximately 58.9243 kN.

== Configure decimal places
Use *Decimals* in the options bar: *Auto* keeps the default display, or select 0–12 fixed decimal places. The setting is saved in the current `.calc` header:
```text
---
title: Example
decimals: 4
---
```
Use `decimals: auto` to return to Auto. This setting affects scalar results, arrays, unit-converted values and numerical substitutions. It does not change stored values, comparisons, plot data or subsequent calculations. Thus a displayed `0.3333` multiplied by three still computes one within Double arithmetic precision. Editing the setting from the control is a single Undo operation.

== Separator and forced page break
Place `@line` on its own line outside a calculation block to draw a thin full-width divider. Place `@newpage` on its own line to start a new page immediately, including when the preceding page still has blank space. Each directive is processed in document order, including in included documents. Consecutive `@newpage` directives can intentionally produce blank pages. They are literal text when used inside a paragraph.

#block(breakable: false)[#lesson("14-layout-and-precision.calc")]

The splitter handles use a drag outline and apply pane sizes when released. Preview fitting is deferred briefly while the window changes size; it does not recalculate the worksheet. This keeps resizing responsive even with several preview pages.

#pagebreak()
= Cover, language and document appearance
== A cover with optional fields
Use Options → Document to edit report identity and enable *Cover page*. The source uses `@cover` before visible content, once in the main document. Empty fields are omitted. `cover-image` is the company logo and `client-image` is the client logo; both use local paths. The default cover adapts to Portrait and Landscape, has no running header or footer, is unnumbered, and is followed by report page 1.
#lesson("17-cover-and-contents.calc")
`language` controls generated labels and the default contents title, preserving authored text. The application controls remain in English.

#pagebreak()
== Options: page layout and report styles
The first tab, Document, edits report identity and cover fields. The Styles tab stores reusable presentation presets in editable .calcstyle text files. Save new creates a preset; Load previews it in this dialog; Update replaces the selected preset; Rename changes its name; Delete asks for confirmation. Document identity is kept separate. Apply commits the selected layout to the worksheet. The development folder is native/styles; installed copies use the editable user data folder tramemath/styles. Saved styles preserve copies of company, client and header images in styles/assets; loading a style copies those assets to the worksheet folder and writes relative references.

The *Hide document settings* checkbox collapses the front matter in the source editor. It never deletes it or excludes it from saves or calculations. Uncheck it, or use the gutter folding control, to expand it.

Choose the gear icon labelled *Options*. Configure margins in millimetres and font sizes in points. Apply writes ordinary front matter into the current `.calc` file; the layout travels with the report. Cancel changes nothing and Undo restores the previous options. Document fields and unrelated metadata are preserved.

Headers accept three literal text lines. A logo can occupy the left, centre or right position. With a left or centre logo, optional text is on the right; with a right logo, text is on the left. Header and footer have independent optional thin separator rules. Footers accept two literal text lines. Configured margins are minimums: the renderer reserves more top/bottom space when running content or array-continuation identification needs it. Header images keep their aspect ratio inside the configured width and height; height defaults to 12 mm.

Font family, size and RGB colour are configurable separately for the cover title/subtitle, heading levels 1/2/3, body, fixed table rows/columns, ordinary table cells, running header and footer. Mathematics and descriptions also have their own base styles. Select a genuine OpenType math font for formulas; New Computer Modern Math is included in Typst. Other families must be available on the computer.

#note[Editor zoom, preview zoom and report typography are different controls. Editor/preview zoom changes the screen view. Options and `>> size ...` change the exported PDF.]
Open `21-document-options.calc` for the complete editable configuration. The principal front-matter fields are:
#reference((
 [*Fields*], [*Meaning*],
 [`margin-top/right/bottom/left`], [Four margins in mm.],
 [`header-line-1/2/3`], [Up to three literal text lines.],
 [`footer-line-1/2`], [Up to two literal text lines.],
 [`header-image`], [Local image path.],
 [`header-image-position`], [`left`, `center` or `right`.],
 [`header-image-width` / `header-image-height`], [Maximum image dimensions in mm; aspect ratio is retained.],
 [`header-rule` / `footer-rule`], [`true` or `false`.],
 [`font-<element>-family/size/color`], [Font family, size in pt, and hexadecimal RGB colour.],
))
Font elements are `cover-title`, `cover-subtitle`, `heading-1`, `heading-2`, `heading-3`, `body`, `table-fixed`, `table-body`, `header`, `footer`, `math` and `description`. For example:
```text
font-body-family: "DejaVu Sans"
font-body-size: 10
font-body-color: "#203547"
font-math-family: "New Computer Modern Math"
font-math-size: 12
font-description-size: 9
```

#pagebreak()
== Landscape and header position
#lesson("25-landscape-options.calc")
The Portrait/Landscape controls and `orientation` metadata change the paper orientation. Fit Width, Fit Page and magnification remain viewing properties.

#pagebreak()
= Hidden calculations, comments and proportional sizes
A line beginning with `%` outside mathematics is a source comment and is omitted. Within calculations, `%` at the beginning of a statement is also a comment; percent fields after an expression retain their unit/description meaning.

`>> hidden` executes its block without printing output, including plots and text messages. Quantities and function definitions remain in context. Errors stay visible and prevent a new valid preview; hiding a block does not hide an error.

Use `>> size 12`, `>> size 18` or a size from 6 to 48 pt to change only that block. The size is the absolute mathematical point size. Descriptions scale using the configured description/math size ratio, so both change proportionally. A later block returns to its own size or the document default. Hidden and size options can be combined.

Outside calculations, blank source lines and standalone `@newline` insert visible blank spacing. `@line` draws a fine divider; `@newpage` forces the next page.
#lesson("18-hidden-comments-and-size.calc")

#pagebreak()
= Markdown tables, reusable templates and parallel content
A table has a header row followed by a Markdown alignment row. Use `:---`, `---:` or `:---:` for left, right or centre alignment. Put a description on a following line beginning with `: `. Cells support inline Markdown and inline mathematics; escape a literal pipe as `\|`.

*Table* opens the graphical manager near the cursor, or creates a new table. Set rows/columns, fixed rows/columns and a description, then fill the editable grid. The Cell value editor handles longer values. Resize columns: their relative widths are saved as positive weights in `widths=...` and respected in the PDF. Fixed rows/columns receive the configured fixed-cell style.

Save template creates a reusable model in the editable `tables` folder. Select a saved description to load it, update the same model without making a copy, rename its description, or delete it. Apply edits the current document; template actions manage the library separately.

A trailing `|` inside calculations puts the next visible calculation alongside the current one. Repeat it for more columns; the last item has no trailing pipe. Outside mathematics, pipes between image references arrange images in parallel with their captions.
#lesson("19-tables-and-parallel-layout.calc")

#pagebreak()
= Function browser and personal categories
The Functions tree is below the file tree with an adjustable splitter. Search by name, signature, category or description. Selecting an entry shows its description below the tree; double-click or Insert adds its name and parameters at the cursor.

To save a function, put the cursor on its declaration and choose Add function. The first comment before the declaration is stored as the description in its `.calc` file. Subfolders form nested user categories and are read recursively. Packaged functions and personal functions remain available offline.

In a source checkout the editable library is `native/functions`. Installed personal functions normally live in `~/.local/share/tramemath/functions`; packaged functions are read from application resources. Functions have the same units, array and execution rules as document functions.
#lesson("20-function-library.calc")

#pagebreak()
= Portable copies with Save as
Save as (Ctrl+Shift+S) writes the current unsaved editor contents to a new `.calc` file. In a different folder it copies referenced local images, cover/client/header logos and recursively included calculations, preserving relative subfolders. The new worksheet and workspace become active; following Save operations target the copy.

Identical existing images are reused. If a destination has the same filename but different contents, the copied asset receives a name such as `image-2.png` and source references are rewritten. Included `.calc` files receive updated references too. An included file whose rewritten contents conflict with a different destination file is also renamed, and include references are updated. Original and existing destination assets are preserved.

Cancel leaves the editor and disk unchanged. Missing dependencies and invalid paths are reported; failure does not create a partial portable copy. Tree Rename and Import remain separate operations and do not rewrite every document in a project.

#pagebreak()
= Large vectors and matrices without clipping
Long vectors wrap between elements at the normal font size. `↪` marks continuation of the same vector, rather than a new matrix row. Row/column vectors and numerical substitutions can continue across pages. Repeated headers show the actual vector name, units and one-based index range on that page, for example *Indices 153–308 / 1200*.

Inputs and results keep separate identities. In `ResultVector = 2*LoadVector`, input pages identify LoadVector with its units; result pages identify ResultVector. Unit conversions appear in the corresponding header.
#lesson("22-vector-continuation.calc")

#pagebreak()
Long matrices continue by whole rows with aligned columns. Repeated headers identify the matrix, units, current column range and C1/C2/etc. Wide matrices use labelled column bands, retaining every cell without reducing the font.

For page-spanning substitutions, divisions may use `÷` and long radicals may use function notation so that an indivisible mathematical box does not cut values. Ordinary compact fractions and matrices retain mathematical layout. Array continuation headers are absent on the cover and on pages without continuing arrays.
#lesson("23-matrix-continuation.calc")

#pagebreak()
= A complete styled report
This lesson combines a cover, custom contents title, running text, shared hidden inputs, sized mathematics, a conditional check, a table and an offline vector plot. All dependencies are in the tutorial folder.
#let report-source = read("tutorial-examples/24-complete-report.calc")
#let report-split = report-source.position("# Checks")
#raw(report-source.slice(0, report-split), lang: "text", block: true)
#pagebreak()
== Checks, table and plot
#raw(report-source.slice(report-split), lang: "text", block: true)
The included input file is:
#lesson("24-report-data.calc")

#pagebreak()
= Export editable Word and OpenDocument reports
== Choose the output for the recipient
#reference((
 [*Format*], [*Use and content*],
 [PDF…], [Stable Typst layout, vector equations and plots. Render successfully first.],
 [Word (DOCX)…], [Editable Word equations (OMML), text, tables and embedded images.],
 [OpenDocument (ODT)…], [Editable Writer formula objects (MathML), text, tables and embedded images.],
))

1. Open `26-editable-export.calc` or your own worksheet. Save included files and keep referenced images with the document.
2. Select whether numerical substitutions should appear, and choose the result decimal places as usual.
3. Choose *Export… → Word (DOCX)…* or *Export… → OpenDocument (ODT)…*. Select the destination and matching extension, then Save.
4. Wait for the status line to report *Exported editable document*. Open the file in Word or Writer; click an equation to edit its notation, or a table cell to edit its contents.

DOCX/ODT export runs in the background. It evaluates the current editor snapshot, including unsaved changes, without requiring a preview first. It neither saves nor modifies the `.calc` source. Included `.calc` files are read from disk in their normal context. The export reuses calculations, unit conversions, decimal formatting and the numerical-substitution option.

Descriptions remain above their equations. Fractions, roots, powers, subscripts, Greek letters, vectors and matrices remain native editable mathematics. Tables retain editable cells, proportional column widths and repeated fixed header rows. Images retain captions and proportions and are embedded; SVG images and plots are converted to PNG using bundled Typst. This conversion affects Office output only: PDF plots remain vector graphics. Hidden blocks execute without appearing; calculation errors stop the export rather than producing a silently incomplete report.

== Editing and layout expectations
Keep the `.calc` and its assets as the calculation record. The Office document is an editable report snapshot: changing an equation in Word/Writer changes its notation and does not recalculate the worksheet. Recalculate in TrameMath and export again for updated results.

Word and Writer reflow text and equations, so line breaks and page counts can differ from the PDF. Very long vectors/matrices may need manual layout adjustments; the Typst PDF's continuation layout is not reproduced exactly. Use available fonts on the recipient's computer. Native contents fields include a readable heading list; update the table of contents in the word processor to obtain current page numbers. PDF retains the reference report layout.

The package includes Pandoc 3.14, its GPL licence and upstream notices. There is no separate Pandoc installation step. Failed conversions leave an existing destination intact. For a missing binary/filter, reinstall the package or restore both `native/bin/pandoc` and `native/assets/office-export.lua` in the source project.

#pagebreak()
== Try the export lesson
The lesson uses a hidden input, engineering units, descriptions, fractions, a matrix, inline mathematics, a table, an SVG image and a plot. Export it to both formats, edit a fraction and a table cell in Word/Writer, then compare with Export… → PDF….
#lesson("26-editable-export.calc")
From an installed copy, the equivalent commands are:
```sh
tramemath-cli 26-editable-export.calc report.docx --substitute
tramemath-cli 26-editable-export.calc report.odt --substitute
```
In the source project, use `./native/bin/calccli` instead. These commands evaluate the saved input file; the graphical exporter uses the current editor snapshot.

#pagebreak()
= Example index and suggested learning route
The package includes all tutorial lessons and the existing examples tree, including nested engineering folders and assets. Make a copy with Save as before experimenting with an engineering example.
#reference((
 [*Lessons*], [*Purpose*],
 [01–04], [First worksheet, structure, units, symbols, scalar functions and reductions.],
 [05–07], [Arrays, arithmetic, indices, slices, logical masks and unit-aware selection.],
 [08–10], [Programming, named/anonymous functions, captured values and plots.],
 [11–16], [Images/links, beam study, function reference, import, precision and unit systems.],
 [17–21], [Cover, hidden/sized blocks, tables/parallel layouts, function browser and Options.],
 [22–25], [Array continuation, complete styled report and Landscape options.],
 [26], [Editable DOCX/ODT equations, units, tables, images and plots.],
))
`24-report-data.calc` supplies lesson 24. Open `25-landscape-options.calc` to compare orientation and centred-header layout. Existing engineering folders retain their original language and authorship.

#pagebreak()
#set par(spacing: 0.5em)
#set text(size: 9pt)
= Shortcuts, diagnostics and limits
== Keyboard reference
#reference((
 [*Shortcut*], [*Scope and action*],
 [Ctrl+S / Ctrl+Shift+S], [Save source / Save as with dependencies.],
 [Ctrl+M], [Insert an inline math field with the cursor inside.],
 [Ctrl+Up / Ctrl+Down], [Previous / next preview page.],
 [Ctrl+Enter], [Render now.],
 [F1], [Open this offline PDF.],
 [Ctrl+mouse-wheel], [Over editor: source font size; over preview: PDF zoom.],
 [Ctrl+Z / Ctrl+Shift+Z], [Editor Undo/Redo (native SynEdit bindings).],
 [Enter / F2 / Delete], [In the tree: open / rename / delete.],
 [Ctrl+Shift+N / Ctrl+I], [In the tree: create folder / import.],
))
== Common diagnostics
- *Unknown variable or unit*: check case, spelling and reading order. Define variables before use and save included files.
- *Incompatible dimensions*: check each expression's physical units. For `d/100cm`, include the unit beside the literal; a nonzero bare threshold is dimensionless.
- *Reserved name*: rename a variable that collides with a unit or `pi`.
- *Array dimensions / slice size*: use `.*` rather than matrix `*` when appropriate; check `size`, `numel` and row/column orientation.
- *Invalid index*: indices start at 1. Numeric zero is not false; use a logical mask when filtering.
- *Circular include*: remove the cycle and keep includes in the same folder.
- *Image outside working folder*: copy/import the asset into the document folder or a subfolder and update its reference.
- *Previous preview retained*: correct the reported calculation line, then render again. An old preview is not the new result.
- *Cannot create preview*: use a writable project directory. Installed bundled examples are copied to a user workspace automatically.
- *Help cannot open*: a system PDF viewer and `xdg-open` are needed. The PDF is also supplied with the package/project.

== Practical limits
The prototype uses real Double arithmetic, not symbolic algebra. There are 10,000 execution steps per block, 32 nested function calls, 2,000 output rows, 10,000 array elements and square inversion/division up to 100 rows. Matrix powers accept integer exponents from −1000 to 1000. Documents are limited to 1 MB, expressions to 4,096 characters, includes to 16 levels / 200 processed documents, and each Typst subprocess to 20 seconds.

Long vectors break between elements and continue across pages. Matrices continue by complete rows; very wide matrices use labelled column bands. Normal numeric font size, units and data order are retained. An individual indivisible expression or a very large cell can still require a clearer source formulation. Suppress unnecessary intermediate arrays with `;` or a hidden block to keep reports compact. Quantities track mass, length and time; only the unit names listed earlier are defined. There are no complex values, dynamic array deletion/resizing, arbitrary MATLAB compatibility or shell commands.

Preview caches live in `.calc-build` beside a document. They can be removed after closing the application; project cleanup preserves caches belonging to an active process. Keep your `.calc` sources and referenced assets as the editable record, and use Export… → PDF… for a stable report.

