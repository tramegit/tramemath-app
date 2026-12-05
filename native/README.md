# TrameMath native prototype

Offline calculation worksheets using Free Pascal/Lazarus and the bundled Typst CLI. The application interface, commands, dialogs and diagnostics are in English. Authored worksheet text is preserved in its original language. No browser, Python or JavaScript runtime is required.

## Run

From the repository root:

```sh
./native/bin/tramemath
./native/bin/tramemath /path/to/workspace
```

The Linux x86-64 GUI uses the native LCL/GTK2 system theme, with standard control colors. The optional editor-only dark mode does not change dialogs or application controls. GTK2/X11 or XWayland, the DejaVu fonts, Cairo and Poppler GLib (`libpoppler-glib8t64`, or `libpoppler-glib8` on older systems) are required. Typst 0.15.1 is included as `bin/typst`; the application uses this copy, not the PATH. No remote Typst packages are used. Typst attribution and Apache-2.0 text are in `licenses/`.

Only the native Pascal/Lazarus implementation is maintained in this project. The former Python/web prototype has been removed.

## Application icon

The approved TrameMath icon adapts the supplied TrameTools identity with a central summation symbol. `assets/tramemath.png` is the high-resolution PNG master, and `assets/tramemath.ico` contains 16, 24, 32, 48, 64, 128 and 256 px versions with transparent corners. The ICO is embedded as `MAINICON` using `assets/tramemath.rc` / `assets/tramemath.res`; the main window receives the application icon. No external icon image is needed when running the binary. Restart an already running instance to see the new icon.

The resource is bundled for direct Lazarus builds. `make gui` rebuilds it automatically with Free Pascal's `fpcres` when the ICO or RC changes. Keep the PNG, ICO and RC as editable/source assets; `make clean` preserves them and the bundled resource. Image generation provenance and the approved prompt are in `assets/icon-generation.txt`.

## Interface

- **Current Folder**: icon-only buttons for **Open**, **Rename**, **Include**, **Delete**, **Create new folder** and **Import**, with English tooltips and accessible names. Right-click a `.calc`, `.png`, folder or empty tree area for the same six actions and matching icons. Actions follow the selection: Include accepts files; Rename accepts files and child folders; Delete accepts files and empty child folders; the workspace root cannot be renamed/deleted here. Double-click or Open a `.calc` to edit, a `.png` to preview, or a folder to make it current. Type a path and press Enter; the Up and Refresh controls are also icon-only. Hidden entries such as `.calc-build` are excluded. Refresh, Save and file operations preserve expanded folders and selection when possible.
- **Source editor**: SynEdit with worksheet syntax highlighting, optional line numbers and editor-only dark mode. Save/discard/cancel protection remains active when leaving an edited document. Hold **Ctrl** and scroll the mouse wheel over the editor to change its font size (6–40 pt). The **Editor zoom** bar above the source also provides **−**, a font-size selector, **+** and **Reset** (11 pt). Shift+wheel does not adjust the font. Editor zoom changes neither the document nor its PDF.
- **Preview**: the Typst PDF is rasterized lazily by the native Poppler/Cairo backend; **Export… → PDF…** copies the vector PDF. Use **−**, **+**, a percentage (10–500%), **Fit Width** or **Fit Page** above the preview. Fit modes follow viewport resizing. Fit Page sizes the selected page to the viewport and keeps all pages at the same scale. Percentage zoom uses 96-DPI-equivalent screen sizing adjusted to the actual screen DPI; Choose Draft (72 dpi), Standard (96 dpi, default) or High (144 dpi); visible pages gain detail at higher zoom, up to 288 dpi. Preview quality does not change exported PDF quality.
- **Page navigation**: **Single page** displays only the page selected by the **Page** spin box or the previous/next buttons. With Single page unchecked, all pages remain visible and the preview scrolls to the selected page. Source edits and renders preserve the requested page and view mode. If the requested page is temporarily absent, the last available page is shown and the counter says **showing N**; the original page is restored when it exists again. Opening a different document resets the requested page to 1. The complete document is calculated and exported in either mode.
- Commands: **Folder**, **New .calc**, **Document**, **Save**, **Paste Image**, **Image Size**, **Plot Settings**, **Render**, **Export…**, **Close**. Export offers PDF, Word (DOCX) and OpenDocument (ODT). Ctrl+S saves; Ctrl+Enter renders.
- **Show numerical substitution before the result**: checked by default. Uncheck to show just the expression and result. Changing the checkbox refreshes the preview without changing the source or calculation results. This is a session-level display option, not stored in the file.

Rendering runs in a worker after 700 ms without typing. A previous preview is marked out of date while there are errors; PDF export requires a valid render. DOCX/ODT export evaluates the current editor independently. Each Typst subprocess has a 20-second limit. Intermediates are in `.calc-build/` alongside the opened source, including when that source is in a subfolder. Close the application before deleting these caches; `make clean` removes the example-workspace caches; caches in other workspace folders can be removed manually after closing the application.

## Folder and import actions

**Create new folder** asks for a name and creates the folder inside the selected directory, or beside the selected file. **Import** opens a dialog with a source path/Browse button, the target folder and an editable destination filename. Import accepts `.png` and `.calc`, copies one file and keeps the original unchanged. Imported filename extensions are normalized to lowercase; existing files, folders and links cannot be overwritten. When a name already exists, the dialog suggests a numbered alternative. Cancel creates no file. Referenced images/includes are separate files and can be imported individually.

After creation/import, the new item is selected in the tree. Import does not replace the current editor document or automatically insert a reference: use Open or Include. Include preserves the existing rules: `.calc` files must be in the current document's folder, while image references may point to subfolders within the document's working folder.

Folder deletion requires an empty directory, including no hidden contents, and asks for confirmation. Renaming a folder containing the current calculation updates that document's path so its unsaved edits can still be saved. Current-editor image references to renamed subfolders are updated; other documents are not rewritten.

With focus on the tree: Enter opens, F2 renames, Delete deletes, Ctrl+Shift+N creates a folder, and Ctrl+I imports. Right-clicking empty tree space targets the workspace root; keyboard context menus target the selected item.

## Worksheet syntax

Markdown subset: paragraphs, numbered headings (`#` through `######`), bold, italic, inline code, simple bullet/numbered lists, `[label](https://...)`, and `![label](figure.svg)`. Use `@summary` for the table of contents; `@contents` is also accepted. Markdown tables with captions/column widths are supported. Nested lists, raw HTML and general fenced-code blocks are outside the supported subset.

```text
---
title: Calculation worksheet
subtitle: Bending moment
author: Paulo
date: 2026-12-01
---

@summary

# Inputs

>>
L = 4 % m % Span length
q = 5 % kN/m % Distributed load
<<

# Results

>>
M = q*L^2/8 % kN*m % Maximum bending moment
<<

The room area is >> 2m*3m % m^2 % <<.
```

### Percent separators

- No `%`: expression or assignment, with SI output units.
- Exactly one `%`: everything after it is a description: `a = 200 % bags of flour`.
- Two `%`: expression, output/input unit, description: `L = 200 % cm % Length`.
- A unit without a description still requires the second separator: `L % m %`.
- Description without an explicit unit: `b = a*2 % Double quantity`, or `b = a*2 % % Double quantity`.

A dimensionless expression with an explicit unit receives that unit. A dimensional expression is converted to the requested compatible unit. Unit-less metadata does not change dimensions. Literal numeric definitions are concise (`a = 200`); expressions retain the formula and result.

### Subscripts and Greek letters

Keep identifiers in portable ASCII and let the renderer typeset them:

| Source identifier | Mathematical appearance |
| --- | --- |
| `A_min` | A with upright subscript min |
| `F_1` | F with numeric subscript 1 |
| `sigma_adm` | σ with upright subscript adm |
| `theta_1` | θ with subscript 1 |
| `F_theta` | F with Greek subscript θ |
| `alpha`, `beta`, `gamma` | α, β, γ |
| `Delta`, `Sigma`, `Omega` | Δ, Σ, Ω |

The first internal underscore separates the base from the complete subscript. Digits remain numbers; word subscripts are upright. A single-letter or Greek subscript keeps its mathematical form. Additional underscores inside the suffix remain literal, so `A_min_x` has the subscript `min_x`. Leading/trailing underscores remain literal identifiers. Powers and function names can also have subscripts, such as `F_1^2` and `f_1(x)`.

All 24 standard lowercase Greek names are recognized, from `alpha` to `omega`; capitalize the first letter for uppercase forms (`Gamma`, `Theta`, `Omega`). Variants: `varepsilon`, `vartheta`, `varphi`, `varrho`, `varsigma`. This is a display convention for formulas, not a change to evaluation: names remain case-sensitive, `F_1` is an independent variable rather than the array element `F(1)`, and Greek-named variables must still be defined. `pi` retains its existing reserved constant meaning. `psi` is now a pressure unit; use `psi_angle` for a Greek psi variable. Direct Unicode Greek variable names and LaTeX backslash identifiers are not calculation syntax. Authored prose and plot labels remain literal text; Unicode Greek characters may be used directly in titles and labels.

See `examples/11-symbols-plot-settings.calc` for quantities, substitutions and a configured function plot.

### Numerical substitution and mathematical layout

When enabled, an assignment such as `b = a*2` with `a = 200` produces:

```text
b = a*2
  = (200)*2
  = 400
```

Values are captured before assigning the new result, so `a = a+1` substitutes the old `a`. Explicitly declared presentation units are retained in substitution; otherwise SI dimensions are used. Unit symbols and function names are not replaced. Literal definitions do not acquire a redundant substitution line. Function arguments are substituted in the calling expression; function bodies are not symbolically expanded.

Block formulas use a dedicated expression renderer with real fractions, powers (including variable exponents), square roots and mathematical function names. Derivation stages are measured and packed into a single left-aligned equation at 12 pt in display style. A continuation row is added only when the next stage exceeds the available width; font size is not reduced to fit. Descriptions appear above block expressions, with space between the description and formula. Inline calculations embedded in prose retain their inline description. Fractions receive their natural height instead of being forced into an inline text line. Long formulas are not automatically reduced in font size; very large expressions may still require manual restructuring. This is mathematical typesetting for expressions and arrays, not a full LaTeX parser or WYSIWYG equation editor.

Inline calculations remain inline and may increase paragraph line height where fractions require it.

### Metadata

Optional front matter must start on the first line between `---` delimiters. Supported single-line strings: `title`, `subtitle`, `author`, `date`. Values may be plain, single-quoted or JSON-style double-quoted. This is not a complete YAML parser.

**Document** opens the metadata dialog. **Apply** updates the source and preview; Ctrl+S persists it. **Cancel** preserves the source. Enter applies and Esc cancels. Unknown fields and comments are preserved by the dialog. Only the main document metadata produces the title; metadata in included files is stripped from their text.

The main title is 24 pt, unnumbered and excluded from Contents. Subtitle is 14 pt; author and date are 10 pt. Heading levels 1–3 use 18, 14 and 11 pt and are numbered. Date is free text; YYYY-MM-DD is recommended.

### Includes

```text
>> include "data.calc" <<
```

The directive must occupy a line of its own and name a `.calc` in the same folder, without path components. Content is inserted at that position, including text, headings and calculations. Definitions are shared in reading order. Includes are read from disk, so save included files before rendering the main document. Cycles and excessive nesting are rejected.

### Expressions and units

Real scalars and homogeneous vectors/matrices, ASCII case-sensitive variable names, `+ - * / ^`, parentheses, scientific notation, implicit number-unit multiplication (`2m`), `pi`, `true`, `false`. Powers associate right; `-2^2 = -4`.

Units: kg, g, m, cm, mm, km, s, min, h, N, kN, Pa, kPa, MPa, GPa, J, W, Hz, rad; composites such as `kN*m`, `m^4`, `m/s^2`. Dimensions: mass, length and time. Variables cannot overwrite unit symbols.

Functions: sqrt, abs, exp, ln/log, log10, floor, ceil, round. Round uses Free Pascal's tie behavior and may differ from Matlab.

Radians: sin, cos, tan, cot, sec, csc, asin, acos, atan, acot, asec, acsc, atan2(y,x).

Decimal degrees: sind, cosd, tand, cotd, secd, cscd, asind, acosd, atand, acotd, asecd, acscd, atan2d(y,x). Conversions: deg2rad/rad2deg. Single-angle arguments must be dimensionless. atan2/atan2d accept quantities with matching dimensions. Small floating-point residuals near zero are possible.

### Vectors and matrices

```text
loads = [10 20 30] % kN % Loads
lengths = [2, 3, 4] % m % Lever arms
moments = loads .* lengths % kN*m % Element-wise products
second = loads(2) % kN % Second element
loads(2) = 25 % kN % Change one element
A = [2 1; 1 3] % Coefficients
rhs = [8; 13] % kN % Column vector
solution = A \ rhs % kN % Solve a square system
entry = A(2, 1) % Row 2, column 1
squared = A^2 % Matrix power
entries_squared = A.^2 % Element-wise power
```

Spaces or commas separate columns; semicolons separate rows. Rows must have equal lengths. `[1 -2]` has two entries; `[1 - 2]` has one expression. Parenthesize more complex entries when needed. Row-vector concatenation such as `[1:3 5]` is supported; nested matrix blocks are not. All entries require compatible dimensions; exact dimensionless zero can adopt the array's dimension.

Indices start at **1**. `A(i,j)` selects a row/column; `A(i)` follows **column-major** MATLAB order. Existing elements may be assigned, with compatible units and optional descriptions. Indices may be scalars, ranges, index arrays or `:`; numeric indices must be dimensionless integers within bounds; indexing does not resize arrays. Assignments copy array data when needed, so changing a copy does not change its source.

#### Slicing

```text
part = v(2:5) % kN % Elements 2 through 5
alternating = v(1:2:end) % kN % Every second element
column = A(:,1) % kN % First column
row = A(1,:) % kN % First row
block = A(1:2,2:end) % kN % Submatrix
flat = A(:) % kN % All elements, in column order
A(:,1) = [10;20;30] % kN % Replace a column
A(1,:) = 0 % kN % Fill a row with zero
```

Ranges include both bounds when reached by the step. Descending ranges such as `end:-1:1` and explicit index arrays such as `A([3 1],[2 1])` are supported. `end` means the last linear element with one selector, or the last row/column with two selectors. It is scoped to the indexed array, including inside nested index expressions; outside indexing it is not an expression constant.

A slice of a vector keeps the source vector's row/column orientation when indexed by a vector. `A(:,1)` returns a column, `A(1,:)` returns a row, and `A(:)` always returns a column in MATLAB column-major order. A matrix indexed by a single index array follows that index array's shape. Empty ranges and empty selections preserve their units. Unit conversion and descriptions use the same `% unit % description` syntax as other calculations.

Slices may be read in expressions, loops, functions and plot arguments. Slice assignments accept a scalar (broadcast to all selected entries) or an array of matching size. With two selectors, rows and columns must match; linear assignments match the element count and consume the right side in column order. Repeated indices are assigned in column order, with the last value taking precedence. Assignments preserve the source units and validate dimensions, shape and bounds before writing. Empty right sides cannot delete entries, and out-of-bounds indices cannot grow an array. Arrays with more than two dimensions are not implemented. Logical selection is described below.

See `examples/09-slicing.calc` for a complete worksheet.

#### Logical indexing

```text
positive = v(v > 0) % kN % Positive loads
selected = A(A > 10kN) % kN % Loads above the threshold
mask = (v > 0) & (v < 5kN) % Combined logical mask
between = v(mask) % kN % Positive loads below 5 kN
A(A >= 10kN) = 0 % kN % Reset selected loads
columns = A(:, [false true true]) % kN % Select columns
```

Array comparisons `==`, `~=`, `!=`, `<`, `<=`, `>` and `>=` produce **logical** masks. They accept equal-sized arrays or a scalar, and enforce compatible physical dimensions. The existing neutral-zero rule permits `v > 0` for a dimensional vector; a nonzero threshold needs compatible units, such as `A > 10kN` or `A > 10000N`. Comparison masks are dimensionless and retain the comparison's shape.

Combine masks with element-wise `&`, `|`, `~` or `!`. These operators accept dimensionless values, equal-sized arrays or a scalar. `&&` and `||` retain scalar short-circuit behavior; use `any(mask)` or `all(mask)` to reduce an array for an `if` condition. Both reductions return a logical scalar; `any([])` is false and `all([])` is true. `sum(mask)` is a numeric count and `mean(mask)` a numeric fraction.

`true`, `false`, comparisons and logical operations create logical values. `logical(values)` converts dimensionless nonzero entries to true and zero entries to false. A pure logical literal such as `[true false true]` is a mask; a numeric literal such as `[1 0 1]` is still a vector of numeric indices, so the zero is invalid. Masks are shown as 1/0 in calculation results, but retain their logical type in memory and when stored in variables. Numeric arithmetic produces numeric values; adding unit metadata also converts a logical result to a numeric quantity.

When both the source and mask are vectors, selection preserves the source's row/column orientation. Logical selection from a matrix returns a column in **column-major** order. Logical row/column selectors can also be combined with `:`, numeric indices or another mask. A short mask selects its true positions; extra false entries beyond the array are harmless, while an out-of-bounds true entry is rejected. All-false masks return an empty quantity with the source's units.

Logical assignments use the same size, unit and validation rules as other slice assignments. The entire selection is checked before changing data. Assigning a scalar fills all selected entries; arrays supply values in column order. Assigning numeric values to a logical array converts them to false/true; assigning logical values to a numeric array stores numeric 0/1. Reading a selection preserves the source's physical units and the usual `% unit % description` convention. Masks also work in user functions and plot arguments. See `examples/10-logical-indexing.calc`.

`+` and `-` accept equal-sized arrays or a scalar. `*` multiplies matrices or scales by a scalar. `/` performs right division by an invertible square matrix, or division by a scalar. `\` solves a square invertible system. `^` accepts square matrices with integer powers from −1000 to 1000, including negative powers. `.*`, `./`, `.\`, `.^` apply element by element, with scalar broadcasting. `'`, `.'`, `transpose(A)` transpose real arrays; `inv(A)` inverts a square matrix. Matrices are real, so conjugate and ordinary transpose coincide.

`start:stop`, `start:step:stop` and `linspace(start, stop, count)` create row vectors. Dimensional colon ranges need an explicit compatible step. `length`, `numel`, `size(A)` and `size(A,1)` / `size(A,2)` inspect dimensions. Single-argument scalar math functions also accept arrays and act element by element, preserving dimensional checks. As in the earlier reduction implementation, `min`, `max`, `sum`, `mean` reduce **all entries** to a scalar, including for matrices; they do not return per-column reductions.

Limits: 262144 array elements; matrix inversion/division is limited to square matrices of at most 100 rows. No numerical linear algebra package is required. Large arrays/formulas can exceed the visible line width: use `;` to suppress intermediate arrays and display selected elements or reductions.

### Anonymous functions and plots

```text
>>
f = @(x) sin(x) + 0.1*x^2 % Smooth function
x = linspace(-5, 5, 101);
y = f(x);
plot(x, y, "b--", "linewidth", 2);
grid on
title("Function plot");
xlabel("x");
ylabel("f(x)");
<<
```

Anonymous functions accept comma-separated parameters and one expression, followed by the usual `% description` or `% unit % description`. Their result obeys normal unit checks. They capture document quantities when defined. User functions first receive the whole array, so they can select slices or reduce it. If a scalar-only operation prevents evaluation, a one-array-argument function falls back to element-by-element evaluation; the scalar expression above therefore also works with a vector. Function definitions and descriptions are typeset in the report.

`plot(y)`, `plot(x,y)` and optional line style and name/value options are supported. `plot(f)` samples a previously defined function at 201 points from −10 to 10; `plot(f,[start stop])` sets the interval, which can have units. These function forms also accept line styles and name/value options, for example `plot(f,[0 5],"color","green","linewidth",2)`. `grid on/off`, `hold on/off`, `title`, `xlabel`, `ylabel` and `line` configure the graph in the same calculation block:

```text
line("xdata", [V0 V0], "ydata", [Mmin Mmax], "color", "red", "linewidth", 1);
title("Diagrama de Momento Fletor");
xlabel("Profundidade [ m ]");
ylabel('Momento fletor [ kN.m ]');
```

Options: `color`, `linewidth` (positive and at most 20), `linestyle`; `line` also accepts `xdata`, `ydata`. Colors: blue/b, red/r, green/g, black/k, magenta/m, cyan/c, yellow/y. Styles: `-`, `--`, `:`, `-.`, optionally prefixed by a short color, such as `r--`. A new `plot` starts a new graph; `hold on` adds subsequent plots to the current graph. All series on a graph must have compatible dimensions per axis. Directly named arrays use their declared display unit; other expressions default to SI. Default labels express the axis scale in SI; explicit labels are preserved as authored. Graph commands are not printed as calculations.

Graphs are vector SVG embedded in Typst and the exported PDF, generated entirely in Pascal. There is no Octave, Matlab, gnuplot, browser or Python dependency. This is a 2D plot subset: circular markers and filled polygons are available, but no legends, subplots, 3D graphics or arbitrary MATLAB graphics properties. See `examples/08-arrays-functions-plots.calc` for a complete worksheet with a beam diagram.

Use `fill(x,y,"blue","facealpha",0.25,"edgecolor","none")` to shade a closed
polygon with at least three vertices. Colors use the existing named palette;
opacity is dimensionless from 0 to 1. Edge color may be a named color or `none`.
Equal-length coordinate vectors may carry physical units. Filled regions render
behind grid lines and curves. Use `hold on` after `fill` to overlay the function.
Plot Settings includes the filled series and preserves its opacity/edge options
when editing color, line style or width. The updated Simpson examples shade the
region between the function and zero, restricted to the integration interval.

#### Plot Settings dialog

Place the cursor near a `plot(...)` or `line(...)` command inside a multiline `>>` / `<<` block, then click **Plot Settings**. The nearest graph is selected initially; the **Graph** list selects another graph by source line, and **Series** selects a plot/overlay curve. A `hold on` group is treated as one graph.

Available controls match the current renderer: **Title**, **X-axis label**, **Y-axis label**, **Show grid**, per-series **Color**, **Line style** and **Line width**. Data expressions are shown read-only. Add/change data, `hold` commands, extra `plot` series and `line` overlays in the source editor. The dialog preserves existing circle markers; marker selection, legends, axis limits, 3D views and arbitrary graphics properties are not offered as controls.

**Apply** writes ordinary worksheet commands, refreshes the preview and groups the source edit into one Undo operation. Edits made while switching graphs/series in the dialog are retained. **Cancel** changes no source. Ctrl+S saves the commands with the `.calc` file. Labels are quoted safely, including embedded quotes, commas and percent signs. Existing data expressions, unit-bearing values, hold commands and unrelated calculations are preserved. Graph settings remain inside their calculation/control region. When a grid change would otherwise affect another graph through inherited state, that graph receives an explicit grid command to preserve its appearance.

Numeric widths must be positive and at most 20. Existing scalar width expressions such as `line_width*2` are preserved and checked syntactically; their value and dimensions are evaluated during normal document rendering. Colors: blue, red, green, black, magenta, cyan, yellow; line styles: solid `-`, dashed `--`, dotted `:`, dash-dot `-.`.

### Programming subset

One statement per line inside `>>` / `<<`:

```text
>>
function output = area(base, height)
  output = base*height;
end

sum_value = 0;
for index = 1:2:5
  sum_value = sum_value + index;
end

if sum_value > 5
  result = area(2m, 3m) % m^2 % Area
elseif sum_value == 5
  result = 0
else
  result = -1
end

counter = 0;
while counter < 3
  counter = counter + 1;
end
disp(counter)
<<
```

`break`, `continue`, `return`, endif/endfor/endwhile/endfunction are supported. Functions have one output and local variables; pass document quantities as arguments. Top-level named function declarations are collected before executing each file, so a function may be called before its declaration, including from an earlier calculation block. Conditional declarations still execute in reading order, as do anonymous function definitions. Includes introduce their context when read.

Named and anonymous functions can be passed as arguments using their bare name,
for example `simpson(f,a,b,n)`. Function parameters are bound to the actual
callable, and aliases preserve captured values when the original name is later
reassigned. Returned anonymous functions retain their local captures. Function
references cannot be used as numbers or stored inside numeric arrays.
Local variables and parameters may shadow unit names, such as `h` for the
integration step; explicit literals such as `1h` and `% h %` still mean hours.
Ordinary assignments inside functions do not generate report rows or consume
the report's output-row limit.

Compound assignments `+=`, `-=`, `*=`, `/=`, `\=`, `^=`, `.*=`, `./=`,
`.\=` and `.^=` use the existing arithmetic and unit rules. Indexed left-hand
sides are supported, for example `A(1,:) += [1 2]`.
See `examples/29-simpson-function-argument.calc` for the supplied Simpson example
with 10,000 subdivisions, a callback and the named function declared last.
Composite Simpson 1/3 requires a positive even number of subdivisions. The
example integrates `sin(x)+0.1*x^2` from 1 to 2 and prints `1.189782` with `%f`.

Comparisons: ==, ~=, !=, <, <=, >, >=. Logic: element-wise `&`, `|`, `~`, `!`; scalar `&&`, `||` with short circuit; `any` / `all` reductions. Conditions must be dimensionless. A trailing semicolon suppresses output. Lines starting with `%` are comments; trailing `%` keeps its worksheet metadata meaning and is not a Matlab comment.

Limits: 1,000,000 execution steps per block (shared with function calls), 32 nested calls, 2,000 report output rows and 4,096 function definitions per document context. No Octave/Matlab installation is used. Not implemented: general `.m` compatibility, complex numbers, array deletion/resizing, implicit matrix expansion, rectangular matrix division/least squares, general string variables/operations, user-defined multiple outputs, nested named functions, switch, try/catch, global or multiple statements per line. No shell execution.

## Build and verify

Free Pascal 3.2.2, Lazarus/LCL and GTK2 development packages are required to compile. SynEdit is used from the installed Lazarus components and listed in the project dependencies. No Rust compiler is needed because the Typst binary is bundled.

```sh
cd native
make all
make test
make demo
```

Command-line conversion:

```sh
./native/bin/calccli input.calc output.typ
./native/bin/calccli input.calc output.typ --substitute
./native/bin/typst compile --root /source/folder output.typ output.pdf
```

Keep generated `.typ` files within the document folder or a subfolder so Typst can resolve local assets.

GUI smoke test (requires a graphical session):

```sh
cd native
lazbuild --ws=gtk2 tests/testgui.lpi
./bin/testgui /path/to/test/workspace
```

The test verifies layout, native colors, editor buttons/Ctrl+wheel, page selection, folder expansion, checkbox changes and rendering. Its extended navigation scenario uses a `subfolder/child.calc` fixture. It writes a screenshot to `/tmp/tramemath-ui.png` and closes itself. The separate metadata GUI test operates only on a disposable `/tmp` workspace.

The file/page integration test creates its own multi-page fixtures, edits the source, shrinks and restores the document, checks continuous-page positioning, and exercises CALC open/rename/include/delete and cancellation. Run it only in a **fresh disposable `/tmp` folder**, as it renames and deletes its fixture files:

```sh
cd native
lazbuild --ws=gtk2 tests/testviewcontrols.lpi
./bin/testviewcontrols /tmp/tramemath-view-test-new
```

CALC **Include** inserts `>> include "file.calc" <<` on its own line and accepts only another calculation in the current document's folder. Renaming the open calculation preserves unsaved source edits and directs subsequent saves to its new name. Renaming an included calculation updates matching include references in the current editor; other documents remain unchanged. Deleting the open calculation asks for confirmation, warns when unsaved edits will be discarded, and clears its editor/preview.

The plot-dialog integration test uses its own disposable workspace and verifies multiple graphs/series, cancel/apply, width validation, data preservation, Undo/Redo, saving and Typst preview:

```sh
cd native
lazbuild --ws=gtk2 tests/testplotsettingsgui.lpi
./bin/testplotsettingsgui /tmp/tramemath-plot-dialog-test-new
```

The browser action test creates disposable files outside and inside its workspace and verifies the icon toolbar/menu, folder operations, PNG/CALC imports, collisions, cancellation, source preservation, references and saving after a folder rename:

```sh
cd native
lazbuild --ws=gtk2 tests/testbrowseractions.lpi
./bin/testbrowseractions /tmp/tramemath-browser-test-new
```

## Source layout

- `calccore.pas`: numeric expressions, dimensions, substitution snapshots.
- `calcprogram.pas`: scalar programming interpreter.
- `calcmath.pas`: expression-to-Typst mathematical layout, subscripts and Greek names.
- `plotsyntax.pas` / `plotsettingsdialog.pas`: graph-command editing and the Plot Settings dialog.
- `calcdoc.pas`: document translation and derivation rows.
- `calcmetadata.pas` / `metadatadialog.pas`: source metadata and dialog.
- `documentoptions.pas` / `optionsdialog.pas`: persistent report options and tabbed editor.
- `docappearance.pas`: report fonts, running headers/footers and safe page areas.
- `calcvectorlayout.pas` / `matrixlabels.pas`: paginated arrays and repeated source/result identification.
- `tablesyntax.pas` / `tablelibrary.pas`: Markdown table serialization and reusable templates.
- `workspacebrowser.pas`: lazy folder tree, icon actions and context menu.
- `workspacefiles.pas` / `importfiledialog.pas`: folder/name validation, non-overwriting file copies and import dialog.
- `calchighlighter.pas`: context-aware worksheet syntax highlighting.
- `mainform.pas`: editor, options, worker and preview.

This is a prototype using Double arithmetic, not a general symbolic CAS. Review results before using them for engineering decisions.


## Editor colors and view settings

**Line numbers** shows/hides the editor gutter; it does not number lines in the PDF. **Editor dark mode** affects only the source editor and its gutter. Both settings, editor/preview zoom and page-view controls are application preferences saved between launches. Neither view options nor font zoom modify the `.calc` source or trigger a document recalculation.

| Token | White background | Black background |
| --- | --- | --- |
| Variable descriptions | Dark green `#006400` | Contrast green `#5CA85C` |
| Headings | Dark blue | Light blue |
| Programming keywords and function calls | Purple | Lavender |
| Numbers | Rust brown | Amber |
| Units | Teal | Light cyan |
| Strings | Brown | Pale gold |
| Metadata | Plum | Pink |
| Comments | Gray | Light gray |

The highlighter recognizes multiline calculation blocks, inline `>> ... <<`, both percent-separator forms, metadata, headings, comments, strings, numbers, units and programming keywords. A single `%` starts a description, while the first of two separators introduces units and the second starts the description. Plain prose remains neutral. The lighter description green in dark mode preserves readability instead of applying the low-contrast dark green from the white palette.

Regression suites cover numeric/document/presentation/unit programming, arrays, functions, plots, slices, logical indexing and symbols; graphical image/file/dialog workflows; and actual PDF geometry, array pagination, repeated headers and report typography.


## Unit-aware control flow and text output

Comparisons such as `if displacement < limit` compare physical quantities in their internal SI representation, so compatible units (for example mm and m) work together. Both branches and `endif` are supported.

`disp('Ok')` and `disp("Ok")` accept literal messages and render them as text. Single quotes inside a single-quoted message are doubled: `disp('It''s OK')`. Percent signs, equation signs and Typst markup inside a quoted message remain literal text. Numeric `disp(expression)` remains supported. This does not add string variables or string concatenation.

A dimensionless exact zero is a neutral value for addition/subtraction and comparisons: `sum_value = 0` can accumulate lengths, and `force > 0` is valid. Nonzero scalars are not silently assigned units. Incompatible physical dimensions are still rejected, including `0m == 0s`.

Dimensional `for` ranges require a step with compatible dimensions:

```text
>>
load = 2 % kN % Applied force
work = 0;
for position = 0m:25cm:1m
  work = work + load*position;
end
disp(work)
<<
```

Range endpoints and step may use different compatible units. Bare zero endpoints are accepted. A dimensional two-bound range such as `0m:1m` is rejected with a request for an explicit step, avoiding an ambiguous implicit unit. Dimensionless `1:5` keeps its usual step of one. Endpoint calculation avoids cumulative floating-point drift and includes mathematically reachable endpoints within floating-point tolerance.

The example `05-unit-programming.calc` reproduces the displacement check with `disp('Ok')`. The unit-programming test suite covers the exact reported snippet, both text quote styles, literal output escaping, conditional branches, loops, zero accumulators and functions returning physical quantities.


## Project cleanup

`make clean` removes build intermediates, test executables and example preview/demo caches. It preserves `bin/tramemath`, `bin/calccli` and the explicitly bundled `bin/typst`. The demo target writes its outputs to `examples/.calc-build/demo/`; editable examples and image assets remain separate from generated files. The root Makefile forwards build/test/cleanup targets to this directory.


## Images and links

**Paste Image** suggests a unique `image-<UUID>.png` name in a dialog. You can rename it before saving; **Cancel** saves no file and changes no source. Names must be local PNG filenames and cannot overwrite an existing file. It then reads the clipboard image, saves it next to the current `.calc`, and inserts `![Image](filename.png)` at the editor cursor. A selection is replaced using the normal editor paste behavior. The file manager refreshes and the preview is regenerated. Open or create a `.calc` first; a clipboard without image data produces an English message. The asset is saved immediately, while the inserted source reference is persisted with **Save** / Ctrl+S. Deleting a reference does not delete its image asset.

The file manager lists PNG files alongside worksheet sources and uses a distinct image icon. Opening a PNG displays an image viewer and does not replace the text editor contents or discard edits. PNG assets are preserved by `make clean`.

Markdown links retain their clickable destination and render blue, italic and underlined in the PDF. Block variable/equation descriptions render above their expressions.

`tests/testimages.lpi` exercises PNG encoding, suggested/custom filenames, name-dialog cancellation, the Open/Rename/Include/Delete menu, cursor insertion, browser listing, image preview and Typst rendering using an in-memory fixture through the same save/insert path. It does not replace the user's system clipboard. Run it only with a fresh disposable `/tmp` folder:

```sh
cd native
lazbuild --ws=gtk2 tests/testimages.lpi
./bin/testimages /tmp/tramemath-image-test-new
```


## Image widths

Specify width immediately after a Markdown image reference:

```text
![Caption](image.png){width=50%}
![Caption](image.png){width=80mm}
![Caption](image.png){width=8cm}
![Caption](image.png){width=3in}
![Caption](image.png){width=240pt}
```

Widths must be positive. Percentages are relative to the available text width and cannot exceed 100%. Supported units are `%`, `mm`, `cm`, `in` and `pt`. Height is never forced, so the original aspect ratio is preserved. References without an option retain the existing 85% default. Only width is supported in the option block; it must directly follow `)`.

Place the editor cursor inside an image reference and click **Image Size**. If the current line contains exactly one image, any cursor position on that line also selects it. The dialog reads its current width (85% if omitted). **Apply** adds or updates the width option and regenerates the preview; **Cancel** leaves the source unchanged. Invalid widths remain in the dialog with an English validation message. The edit can be undone/redone and saved normally. Other images and the surrounding paragraph are preserved.

## Min/max and vectors

```text
>>
Vrd1 = 100 % kN % First resistance
Vrd2 = 80000 % N % Second resistance
Vrd = min(Vrd1, Vrd2) %kN%Cortante
values = [Vrd1, Vrd2] % kN % Resistance vector
Largest = max(values) % kN % Maximum resistance
Smallest = min([Vrd1, Vrd2]) % kN % Minimum resistance
<<
```

`min` and `max` reduce one or more comma-separated scalar arguments or all entries of a vector/matrix. Array literals accept spaces or commas for columns and semicolons for rows, such as `[a b; c d]`. Named vectors can be stored and reused by the reductions. Vector items must have compatible dimensions; values in different compatible units are compared internally in SI. The requested output unit and description use the same `% unit % description` convention as any other expression.

Vectors with an explicit metadata unit are supported (`loads = [1,2] % kN % Loads`). Array arithmetic, indices/slices and element-wise operations are supported as described above. Reductions return a value, without a second index output. Empty reductions are rejected. Exact scalar zero follows the existing neutral-zero dimensional rule.

The file `06-min-max-images.calc` demonstrates both features. Tests cover mixed compatible units, metadata, named/literal vectors, invalid dimensions, image syntax, dialog cancellation/application/validation/undo, and PDF image geometry preserving aspect ratio.


## Sum and mean

`sum(vector)` returns the total and `mean(vector)` returns the arithmetic average. Both accept a named vector or a literal row/column vector with compatible units. They preserve the physical dimension and support the usual output unit and description fields:

```text
>>
Vrd1 = 100 % kN % First resistance
Vrd2 = 80000 % N % Second resistance
values = [Vrd1, Vrd2] % kN % Resistance vector
Total = sum(values) %kN%Soma
Average = mean(values) %kN%Média
<<
```

The results above are 180 kN and 90 kN. Elements with incompatible dimensions are rejected. `sum([])` is zero; summing an explicitly unit-labelled empty vector retains that dimension. `mean([])` is rejected instead of producing a non-finite result. These functions take one vector/matrix, not a Matlab-style dimension parameter or multiple comma-separated scalar arguments.

## Quantities inside expressions

A number followed immediately by a unit (or separated only by spaces) is parsed as a single physical quantity. In particular, `d / 100cm` means `d / (100 cm)`; it is not `(d / 100) * cm`. The mathematical renderer uses the same grouping.

```text
>>
d = 30 % cm % Depth
k = 1.6 - (d / 100cm) % Dimensionless factor
<<
```

Here `d` is internally 0.3 m and `100cm` is 1 m, so the ratio is 0.3 and `k` is the dimensionless value 1.3. Explicit parentheses (`d / (100cm)`) remain recommended when clarifying compound denominators. Use `*`, `/` and parentheses to make compound unit products unambiguous: for example `force / (200 MPa)` or `distance / (2 m/s)`.

Unit powers keep their engineering meaning: `2m^2` is `2*(m^2)`, whereas `(2m)^2` is `4m^2`. To multiply a scalar fraction by a unit, write `(1/2)*m`; `1/2m` now means `1/(2m)`. See `07-sum-mean-unit-literals.calc` for a complete example.


## Release 0.3.0: interface, tutorial and Debian package

The workspace toolbar keeps Up, Refresh, Open, Rename, Include, Delete,
Create new folder and Import in one icon-only row. Shared antialiased icons,
English hints and grouped commands improve navigation. Help (F1), immediately
before Close, opens [the complete offline tutorial](docs/TrameMath-Tutorial.pdf).
Editable tutorial examples are in `docs/tutorial-examples/`.

Build the application, tutorial and Debian installer from the repository root:

```sh
make all
make test
make docs
make deb
```

Packaging requires Debian build tools (`dpkg-dev`, `binutils`,
`desktop-file-utils`, ImageMagick) in addition to Lazarus/FPC. The release script
currently expects Lazarus 4.8.0 license files. The amd64 package targets Linux
Mint 22 / Ubuntu 24.04 and derives runtime dependencies from the linked binary.
It includes Typst, examples, licenses, desktop integration and the tutorial.

Install with `sudo apt install ./dist/tramemath_0.6.1-1_amd64.deb`.
Launch `tramemath` or choose it in the application menu. The first installed
launch copies examples into `$XDG_DATA_HOME/tramemath/workspace` (normally
`~/.local/share/tramemath/workspace`), preserving existing user files.
`tramemath /path/to/file.calc` opens a worksheet directly. `tramemath-cli` is
the command-line compiler. Help uses the system PDF viewer.

`make clean` removes build objects, test executables and inactive preview
caches, keeping application binaries, Typst, source files, user worksheets,
the tutorial PDF and the final installer in `dist/`.


## SMath import, precision and page layout (0.3.0)

The tree's Import action accepts SMath `.sm` worksheets and converts them to
validated `.calc` documents before writing. Supported scalar formulas, units,
descriptions, nested areas and conditionals are retained. Greek/dotted names
are normalized and text-valued status variables are lowered to identifiers
plus conditional `disp` output. Unsupported regions or plugin features are
reported with their worksheet position; no partial destination is created.
The source and existing destination files are never overwritten.

```sh
./native/bin/calccli --import-smath source.sm destination.calc
```

Decimals in the options bar offers Auto or 0–12 fixed decimal places. Its
`decimals: 4` document metadata affects results and substitutions, while all
arithmetic, array operations and plot data retain their original precision.
Use standalone `@line` for a thin divider and `@newpage` for a forced page break.
See `native/examples/12-layout-and-precision.calc` for a complete example.

Startup icon antialiasing runs in memory instead of reading individual X11
pixels. Splitters use a drag outline, preview resizing is debounced and child
geometry updates are batched. These changes avoid repeated page layout during
a drag. The upgrade GUI regression exercises 100 window/pane resizes, six-page
rendering, the SMath import dialog and precision changes/Undo.


## Text flow and engineering units (0.4.0)

Math in prose (`Before >> 2m*2m % m^2 % << after.`) is rendered inline;
only block equations receive display alignment. Single source newlines in
prose are preserved. Blank lines create paragraphs, and lists, headings,
calculation blocks and page directives retain their own structure.

The shared unit registry in `src/calcunits.pas` supplies evaluation, formula
layout, syntax highlighting and SMath conversion. New engineering units include:

| Quantity | Units |
| --- | --- |
| Length | in, inch, ft, yd, mi, mil, thou, um |
| Mass | lb, lbm, oz, slug, ton_us, ton_uk, tonne, mg |
| Force | lbf, ozf, kip, klbf, gf, kgf, tf, tonf, MN, daN |
| Pressure | psi, ksi, psf, ksf, bar, mbar, atm |
| Metric technical mass | utm, hyl |
| Energy | ftlbf, inlbf, kJ, MJ |
| Power | hp (mechanical), cv (metric), kW, MW |
| Time aliases | sec, hr, day |

MKS base units m/kg/s remain available. kg and lb denote mass; kgf and lbf
are force. tf/tonf is metric tonne-force. Use tonne for metric mass, ton_us
for 2000 lb and ton_uk for 2240 lb. psi is reserved for pressure; use
psi_angle for a Greek psi variable. t and L remain available as variables.
Compose units such as kgf/cm^2, kip*ft and in^4. Prefixes are explicit,
case-sensitive names; temperature units are not included.

Conversion definitions: [NIST SP 811](https://www.nist.gov/pml/special-publication-811/nist-guide-si-appendix-b-conversion-factors).
See `examples/13-text-and-unit-systems.calc`. `make test-layout` performs a
physical PDF geometry check with bundled Typst and development tool pdftotext:
prose before/after inline math must share a baseline, and consecutive source
lines must have separate baselines. It does not add a runtime dependency.

## Release 0.6.0: document Options and report typography

The Options gear edits report margins, running text, logos, separator rules
and font families/sizes/colors. Settings are written to the .calc front matter.
Header text accepts three lines; footer text accepts two. A header logo can be
left, centered or right, with text on the appropriate side. Margins are minimums:
the renderer reserves sufficient space for running text and continuation headers.

Use a sized calculation block to scale mathematics and its descriptions together:

```text
>> size 18
area = 2m*3m % m^2 % A larger formula and description
<<

>> hidden size 12
background_value = area/6m^2;
<<
```

Sizes range from 6 to 48 pt. The value is the absolute mathematical size;
description size follows the configured description/math ratio. It is distinct
from editor and preview zoom.

Report font groups include cover title/subtitle, heading levels 1/2/3, body,
fixed table rows/columns, table content, running header/footer, math and
descriptions. New Computer Modern Math is included in Typst and recommended
for formulas. Custom fonts must be available on the target machine.

Supported Markdown now includes tables with captions, fixed rows/columns and
serialized relative column widths. The Table manager can load, save, update,
rename and delete reusable templates. Their source remains editable in tables.
A trailing | in calculations joins the next visible calculation; pipes between
image references place images alongside one another with their captions.

Outside math, a leading % comments out a source line; @newline and blank source
lines preserve visible blank spacing. >> hidden executes without rendering its
output, while errors remain visible. @summary may have a custom title and its
default follows language: en/pt/es. @cover creates an unnumbered cover from
Document fields, including optional client and client-image.

Long vectors and matrices paginate without reducing the numeric font. Continued
vectors repeat names, units and exact visible one-based index ranges. Continued
matrices repeat names, units and column identification; wide matrices use
labelled column bands. Substituted inputs and calculated results keep their
own names and units.

Save as (Ctrl+Shift+S) copies local images/logos and included calculations with
the document when changing folders. Identical assets are reused; differing
destination files are preserved by renaming copies and updating .calc references.

The updated PDF tutorial and its 26 lessons are in docs and
examples/tutorial. The preview and preference additions below are described
here; the tutorial PDF has not been regenerated in this change.
The installer recursively includes existing examples, functions and templates;
hidden caches and build/editor temporary files are excluded.


## Native PDF preview and application preferences

The preview compiles the report once to PDF through a persistent `typst watch`
process, then rasterizes pages from that exact PDF with native Poppler/Cairo.
It does not use HTML or an embedded browser. Recalculation, PDF compilation and
page rasterization run in a worker. Typst retains its incremental compilation
cache between source changes in the same document folder.

Preview quality: **Draft (72 dpi)**, **Standard (96 dpi, default)** and
**High (144 dpi)**. Zooming above 100% increases resolution for visible pages,
up to 288 dpi. Only visible pages and immediate neighbours are loaded; distant
bitmaps are released and their files can be reused within the current revision.
Quality changes, scrolling, zoom and resizing do not recompile the document.
**Export… → PDF…** copies the same vector PDF; preview resolution does not degrade it.

On normal close, preferences are stored as editable INI text in
`$XDG_CONFIG_HOME/tramemath/state.ini` (normally `~/.config/tramemath/state.ini`).
These include the last workspace/document, window position/size/maximized state,
pane sizes, editor theme/font/gutter/folding, numerical substitution, automatic
rendering, preview quality/zoom/single-page mode/page, and editor caret/scroll.
Explicit command-line files/folders take precedence over the remembered file.
Unsaved source still uses the existing Save/Discard/Cancel prompt; preferences
are not an autosave or recovery copy of unsaved calculations.

The Header tab in Options now has width and height (mm), preserving image
proportions inside the configured box. `header-image-height: 12` is the legacy
default. Header height is included in reserved page space in either orientation.

Styles preserve cover/company, client and header images as content-named copies
in the editable `styles/assets/` folder. Loading a style copies them into
`style-images/` under the current document folder and updates relative paths.
Existing image content is preserved, identical copies are reused, and document
identity text such as title/client/author remains independent of the style.

The Functions toolbar includes **Open** for functions backed by user `.calc`
files. It opens the actual library source in the editor, using the normal
unsaved-change prompt before replacing the current worksheet. Built-in
functions and categories have no editable source file and disable this button.

Run `make test-preview` for backend/settings tests. `tests/testpreviewgui.lpi`
checks lazy pages, quality, adaptive zoom, bitmap eviction, opening a user
function and preference restoration across two launches. Run GUI tests with
isolated `TRAMEMATH_STATE_FILE` and `TRAMEMATH_USER_FUNCTIONS` paths in `/tmp`.


## Editable Word and OpenDocument export

Use **Export… → Word (DOCX)…** or **Export… → OpenDocument (ODT)…**.
**PDF…** retains the existing vector-PDF export. Office export evaluates the
current editor snapshot, including unsaved edits, without requiring a PDF
preview first. It runs in the background and does not change or save the .calc.

The bundled `bin/pandoc` is the official Linux amd64 static Pandoc 3.14 binary.
The archive checksum and upstream source links are recorded in
`licenses/Pandoc-NOTICE.txt`; the GPL and upstream copyright notices are
included. No Python, Haskell compiler, LibreOffice or LaTeX installation is
required to export. SVG images/plots are converted with the already bundled
Typst; original PNG/JPEG images are embedded directly. LibreOffice is used
only as an independent developer rendering check.

The exporter shares the worksheet's calculation engine, units, requested result
units, decimal formatting, descriptions, substitutions, programming and include
context. It preserves inline calculations, comments/hidden blocks, headings,
lists, links, native editable tables with proportional column widths and repeated
header rows, image captions/widths, and parallel calculation/image rows.

Equations are native OMML in DOCX and embedded editable MathML formula objects
in ODT, including fractions, roots, powers, subscripts, Greek letters and arrays.
They are not screenshots. The report is an editable snapshot: editing an equation
in Word/Writer edits its notation; calculations are performed in TrameMath.

Covers, client/company logos, page orientation/margins, heading/body/description
fonts, running headers/footers and configured header-image dimensions are mapped
to Office structures. DOCX and ODT flow according to the word processor; exact
pagination can differ from the Typst PDF; very long mathematical arrays may
need layout adjustments in the word processor. Native table-of-contents fields include
a readable heading cache; update fields in Word/Writer for current page numbers.

A failed conversion leaves an existing destination intact. Temporary images and
intermediate markup are removed after export. Pandoc uses an isolated data folder
and the application's bundled structural filter, not user-installed defaults.

Command line examples (using the bundled binaries):

```sh
./native/bin/calccli worksheet.calc report.docx --substitute
./native/bin/calccli worksheet.calc report.odt
```

`make test-office` verifies calculations and parses the Office ZIP/XML containers
independently to confirm editable math, units, inline flow, table widths/headers,
embedded images, running matter and safe failure handling. The optional
`tests/testofficegui.lpi` tests the native save dialogs, cancellation, background
export and unsaved editor snapshots in a disposable /tmp workspace.

## Modulo in the Octave style

`mod(x,y)` returns the remainder `x-y*floor(x/y)`, rather than the quotient.
The remainder follows the divisor's sign: `mod(-1,3)=2` and `mod(1,-3)=-2`.
As in [Octave](https://docs.octave.org/latest/Utility-Functions.html#index-mod),
`mod(x,0)=x`, with tolerance near exact decimal multiples such as `mod(0.3,0.1)`.
Inputs may be real scalars, equal-sized vectors/matrices, or an array and a
scalar. Compatible physical units are retained; for example,
`remaining = mod(105cm,20cm) % cm % Remaining length` displays 5 cm.
Descriptions, substitutions and conditions such as `if mod(index,3)==0` work
normally. The function is listed under Arithmetic in the Functions browser.
The existing Double precision limits still apply to large integers.

## FEM buckling and symmetric eigenproblems

The native Pascal engine now runs `examples/27-column-buckling-fem.calc`, the
supplied kN-cm beam-column model, without Octave or an external numerical library.
`examples/28-column-buckling-report.calc` presents the same model compactly,
using hidden setup and converting the plotted coordinate from cm to m.

Added array functions: `zeros(n)`, `zeros(rows,columns)`, `zeros([rows columns])`,
`ones`, `eye`, `diag(A[,offset])`, `setdiff(a,b)`, `sort(A)` and `real(A)`.
Arrays may contain up to 262,144 elements, allowing the supplied 102-by-102
assembled matrices. Existing matrix-division limits are unchanged.
`diag`, sorting and set difference preserve compatible physical units.
Sorting is stable and ascending; matrices sort down columns (row vectors sort
across). Set difference currently accepts vectors and returns sorted unique
values. `real` preserves real values and units; complex arithmetic is not added.

```text
>>
[sorted, indices] = sort([3 1 2]*kN);
[remaining, original_indices] = setdiff([4 2 1], [2]);
[V, D] = eig([2 1;1 2], eye(2));
eigenvalues = diag(D) % Eigenvalues in ascending order
<<
```

`eig(A)` solves a real symmetric eigenproblem. `eig(A,B)` solves
`A*V = B*V*D` for real symmetric matrices with numerically positive-definite B.
One output returns the ascending eigenvalue column vector; `[V,D]` returns
paired eigenvector columns and a diagonal eigenvalue matrix. The limit is
256 rows. Nonsymmetric, singular/indefinite B and nonconvergent problems are
reported as errors; there is no general complex or QZ eigensolver.
The solver uses diagonal equilibration, Cholesky triangular solves and cyclic
Jacobi rotations, without forming an inverse. Its generalized reduction follows
the [symmetric-definite formulation documented by LAPACK](https://netlib.org/lapack/lug/node54.html).
Eigenvalue dimensions are A's dimensions divided by B's; eigenvectors are stored
as dimensionless numerical coefficients, normalized so numerically `V'*B*V=I`.
The signs and bases within repeated eigenspaces need not match another solver.

Multiple assignment is available for `eig`, `sort` and `setdiff`, with one or
two plain variable names. Optional descriptions are supported; apply requested
output units individually afterwards, because different outputs may have
different dimensions (for example sorted values versus indices).
Matrix variables may shadow a unit name, allowing the conventional geometric
matrix name `kg`. Bare `kg` then refers to the matrix, while explicit `2kg` and
`% kg %` still mean kilograms. Scalar unit names, pi, true, false and end remain
reserved. All elements within one quantity matrix must still have homogeneous
physical dimensions: the FEM example uses numerical entries in the documented
kN-cm convention because displacement and rotation DOFs differ dimensionally.

Programming accepts `...` continuations, multiline bracketed arrays and comments
after a suppressed statement such as `value=1; % comment`. Error locations keep
the original first physical line of a continued statement. Comments/descriptions
retain the existing `%` convention. Named library functions share this parsing.

`printf` and `fprintf` append formatted report text with `\n`, `\t`, `%%`,
`%d/%i/%u`, `%f`, `%e/%E`, `%g/%G` and `%s` (quoted literals), field widths,
precision and basic padding. Arrays are consumed in column-major order, repeating
the format. Adjacent calls share a text block, preserving their line breaks.
`fprintf` optionally accepts console descriptor 1 or 2; external file output is
not implemented. Numeric expressions use SI values or a directly named variable's
preferred display unit. Convert explicitly for a specific formatted output unit.
Format width is limited to 256, precision to 16 and text to 65,536 characters.

`figure` / `figure()` starts an independent report graph. `plot(x,y,'-o')`
adds circular markers; `'o'` gives marker-only data. The equivalent name/value
option is `"marker","o"` (or `"none"`). Plot Settings preserves these markers
when editing the other graph properties.

The supplied script prints all unsuppressed initial arrays, including K and G.
Use semicolons or the compact hidden-setup example for a shorter report. In the
original script L and x are in cm although the axis says m; the compact example
uses `plot(x/100,...)` to make that label correct. If filtering eigenvalues in a
modified model, filter the corresponding columns of V with the same mask before
sorting; otherwise the load and mode indices can lose their association.

Run `make test-fem` (also included in `make test`) for range/overflow-checked
array, console, continuation and FEM regressions. The full 100-load spectrum and
51 first-mode samples are compared with checked-in GNU Octave 8.4.0 reference
data, up to eigenvector sign. The suite also verifies all eigenpair residuals,
B-orthogonality and the analytical pinned Euler load when springs are removed.
Octave is used only to generate independent reference data, not at runtime.
