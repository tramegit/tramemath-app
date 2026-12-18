#set document(title: "TRAME Math - Learn by Example", author: "Paulo C. Ormonde / TRAMETOOLS")
#set page(paper: "a4", margin: (top: 18mm, bottom: 18mm, x: 19mm), numbering: "1", footer: context [#text(size: 8pt, fill: rgb("#526575"))[TRAME Math 0.9.0 · Learn by example] #h(1fr) #counter(page).display("1")])
#set text(font: "DejaVu Sans", size: 9.2pt, lang: "en", fill: rgb("#203444"))
#set par(leading: 0.6em, spacing: 0.7em)
#set heading(numbering: "1.1")
#show heading.where(level: 1): set text(size: 19pt, fill: rgb("#07546c"))
#show heading.where(level: 2): set text(size: 12pt, fill: rgb("#07546c"))
#show link: it => text(fill: rgb("#075e9b"), underline(it))
#show raw.where(block: true): it => block(width: 100%, breakable: true, fill: rgb("#f1f5f8"), inset: 8pt, radius: 3pt, above: 7pt, below: 7pt)[#text(font: "DejaVu Sans Mono", size: 7pt, it)]
#let note(title, body) = block(width: 100%, breakable: true, inset: 10pt, stroke: (left: 2pt + rgb("#0d8b86")), fill: rgb("#eff8f5"))[#strong(title)#linebreak()#body]
#let shot(file, caption, width: 100%) = figure(image("screenshots/" + file + ".png", width: width), caption: caption)
#let excerpt(file) = {
 let source = read("tutorial-examples/" + file).split("\n")
 let selected = (); let meta = false; let inCalc = false
 for (i, line) in source.enumerate() {
  if i == 0 and line == "---" { meta = true; selected.push(line); continue }
  if meta { selected.push(line); if line == "---" { meta = false }; continue }
  if line.starts-with(">>") { inCalc = true }
  if inCalc { selected.push(line); if line == "<<" { inCalc = false }; continue }
  if line.starts-with("@") or line.starts-with("|") or line.starts-with("![") or line.contains(">>") { selected.push(line) }
 }
 let truncated = selected.len() > 38
 raw(selected.slice(0, calc.min(38, selected.len())).join("\n") + if truncated { "\n% Excerpt: open the .calc file for the complete worked source." } else { "" }, lang: "text", block: true)
}
#align(center)[
 #v(5mm)
 #image("../assets/tramemath.png", width: 30mm)
 #v(6mm)
 #text(size: 32pt, weight: "bold", fill: rgb("#07546c"))[TRAME Math]
 #v(3mm)
 #text(size: 22pt)[Learn by Example]
 #v(4mm)
 #text(size: 12pt)[Readable calculations. Reusable technical knowledge.]
 #v(4mm)
 Version 0.9.0 · Linux amd64 · 18 December 2026
 #v(6mm)
]
TRAME Math combines Markdown-style writing, physical units and a practical subset of MATLAB/Octave-style mathematics and programming in plain-text `.calc` files. The native Pascal application calculates locally; Typst typesets the PDF; Pandoc creates DOCX/ODT reports with editable equations.

Developed by Paulo C. Ormonde for daily structural-engineering work at TRAMETOOLS, the project is used for calculation reports, procedure documentation, research and teaching. Its central value is the content that can be collected, inspected and reused.

#note[Start with a small change.][Open lesson 01, change one length, compare the result, save, and export. Each lesson below states a goal, an action and an expected starting behaviour.]

#link("https://trametools/tm")[Project page] · #link("https://github.com/TrameGit/tramemath-app")[Source code / MIT licence] · #link("https://www.linkedin.com/in/paulo-ormonde-75354836/")[Author on LinkedIn]
#pagebreak()
#outline(title: [Learning route], depth: 2, indent: auto)
#pagebreak()
= Set up a writable learning workspace
Install the amd64 Debian package on a compatible Ubuntu 24.04 / Linux Mint 22 system:
```sh
sudo apt install ./tramemath_0.9.0-1_amd64.deb
tramemath
```
The package includes Typst, Pandoc, examples, editable resources and this offline guide. System Qt 5, Poppler/Cairo and fonts are normal desktop dependencies. No Python, browser, Octave, LaTeX or LibreOffice runtime is required to calculate and export. Word or Writer can edit the resulting Office reports.

On installation, bundled examples are copied to a writable user workspace, normally `~/.local/share/tramemath/workspace`. The lessons are in its `tutorial` subfolder. Existing user files are never overwritten. After an update, copy `/usr/share/tramemath/docs/tutorial-examples/` to a new writable folder if you want fresh versions of every lesson.

In a source checkout, use `native/examples/tutorial/`; the same worked files are in `native/docs/tutorial-examples/`. Keep included `.calc` files and their images together. In the file tree, use Open, Rename, Include, Delete, New folder and Import; the context menu follows the selected file or folder.

#note[Options → System][Select one of 16 languages for the interface and generated labels. The default English / document language mode respects the worksheet language. Click a shortcut field and press the desired keys. Delete clears a binding. Restore shortcuts resets all bindings.]

= Read the interface, then make one edit
#shot("qt5-light", [The current native interface: files and functions at the left, source in the middle, PDF preview at the right. Screenshots retain their original resolution for zooming.])
1. Open a `.calc` from the current folder.
2. Change a value in the source. Automatic calculation is on by default; Render / Ctrl+Enter works when it is off.
3. Read a description, expression, optional numerical substitution and result together.
4. Save with Ctrl+S. Use Export to make a report snapshot.

Ctrl+M inserts an inline math field. Ctrl+wheel zooms the editor or preview. Enable *Autocomplete*, type a prefix, use the arrow keys to select a suggestion and press Tab to insert it. Esc closes the list. *Dark page* inverts preview colors without changing the export.

Use Draft (72 dpi), Standard (96 dpi) or High (144 dpi) for the preview. This does not reduce the vector PDF export. Fit Width, Fit Page, Single page and the page selector help keep a long report on the page you are reviewing. Ctrl+Up/Down changes preview pages. Page view, preview quality and other session state are restored on restart.

= The small syntax you will use repeatedly
```text
---
title: My calculation
language: en
---
@summary My contents
# Inputs
>>
L = 6 % m % Span
q = 12 % kN/m % Load
M = q*L^2/8 % kN*m % Maximum moment
<<
The result is >> M % kN*m % <<.
```
One percent separator introduces a description. Two separate an optional output unit and a description. A unit literal may also be part of the expression: `k = 1.6 - d/100cm` is dimensionless when `d` is a length. A semicolon calculates without printing the statement. Descriptions appear above display expressions; simple definitions do not repeat their value.

Outside calculation regions, a percent sign at the start of a line is a non-rendered comment. Empty source lines and `@newline` add vertical space; `@line` adds a separator; `@newpage` forces a new page. Numbered headings use Markdown `#`, `##` and `###`. Images, links, lists and tables use the supported Markdown subset.

A hidden calculation block executes normally; it does not hide errors. `>> size 18` scales mathematical notation and descriptions proportionally. Long vectors and matrices wrap and paginate with continuation information. Oversized scalar substitutions wrap without reducing the font; fractions stay stacked when they fit, while an oversized fraction uses explicitly grouped division.

Write `@include "data.calc"` on a line outside calculation blocks. The included file may mix Markdown and calculations. Its variables remain available in subsequent expressions. Use `@decimals 4` to change precision from that line and `@decimals` to restore the document default. Place `@symbology` where the list of variables and descriptions should appear.
Use `@sub` or `@nosub` on a separate line before a calculation block to show or hide numerical substitution. The checkbox sets the initial state. Each directive applies until the next switch, including across included files. Numeric matrix definitions appear once.

For `A = [1 2; 3 4]`, `sum(A)` returns `[4 6]`, `sum(A,2)` returns `[3; 7]` and `sum(A(:))` returns 10. As in Octave, `mean`, `any` and `all` also reduce along the first non-singleton dimension by default.

Use `>> code` through `<<` to execute a block and print its original source in a shaded monospace listing. Later calculations can use its variables. Use `>> source` for a listing without evaluation. Import a GNU Octave `.m` file as a listing or select *Import as calculation* for supported syntax. Octave export expands includes and uses SI values, with comments explaining unit conversions. Review external functions and plotting commands before running the script.

#pagebreak(weak: true)
= Worked lessons
#let lessons = json("lessons.json")
#for (i, lesson) in lessons.enumerate() [
 #if i > 0 { pagebreak(weak: true) }
 == #text(str(i + 1) + ". " + lesson.title)
 #text(size: 8pt, fill: rgb("#526575"))[Open: #raw("tutorial/" + lesson.file)]
 #note[Goal][#text(lesson.goal)]
 *Do this:* #text(lesson.action)

 *Starting result or behaviour:* #text(lesson.expected)

 #excerpt(lesson.file)
 #if i == 9 [
  *Try the graph workflow:* put the cursor on a graph to edit it. Outside a calculation region, Plot Editor creates a new calculation block and plot at the cursor. Apply writes the commands as one undoable change; OK applies and closes; Cancel discards changes since the last Apply.
 ]
 #if i == 10 [
  *Paste Image* and *Image* share a dialog for the filename, description, width (10–500%) and position. Example: `![Beam](beam.svg){width=65%; align='right'}`. Renaming also changes the file on disk. Save the worksheet to keep its references current.
 ]
 #if i == 16 [#shot("options-document", [Document is the first Options tab. Set cover, client and logos here. Choose the language on System.])]
 #if i == 18 [#shot("table-editor", [Edit cells, fixed rows/columns, the caption and reusable templates. Drag column borders to store the widths in the worksheet.])]
 #if i == 20 [
  #shot("options-styles", [Save new, load, update, rename and delete document styles. Images are copied with the style.])
  #shot("options-page", [In Summary, clear Number for unnumbered headings or choose Start at. Header and Footer controls provide an optional rule, up to three header lines, two footer lines, logo position and image height.])
  #shot("options-fonts", [Set family, size and colour for cover text, headings, body, table sections, mathematics, descriptions and running matter.])
  #shot("options-header", [Choose a header logo, its position and height, up to three text lines, and the separator rule.])
  #shot("options-footer", [Set two footer lines and the optional footer separator.])
 ]
 #if i == 26 [
  #shot("plot-editor", [The Plot Editor has a data browser, series and axes settings, parameters, generated commands and a live preview.])
  *Supported 2D commands:* plot, scatter, stem, stairs, bar, barh, area, fill, hist, errorbar, semilogx, semilogy, loglog, fplot, tmparametric, polar, imagesc, contour and line. Line styles, markers and legend positions have dropdown choices. RGB picker buttons supplement colour names and hex values. Inapplicable controls and pickers are disabled; their stale values are not sent to the renderer.

  *Preserve intent:* scalar scatter area is converted to the editable marker size; positional histogram counts and contour levels appear in their controls. Repeated Apply preserves an unchanged source. Functions defined earlier, their aliases and captured values remain available for polar/function/parametric previews.
 ]
 #if i == 27 [
  #shot("worksheet-data", [Create Data and Save Changes are explicit actions. The grid retains units and descriptions.])
  A data edit is staged in Plot Editor; Apply updates the worksheet. Incorrect arguments or types produce an inline diagnostic and keep the editor open. Correct the input and wait for a valid preview before applying.
 ]
 #if i == 33 [
  #shot("about", [About includes project, source, author and LinkedIn links, plus third-party credits.])
 ]
]
#pagebreak()
= Choose an output and review it
*PDF* retains the Typst layout and vector mathematics/plots. *DOCX* and *ODT* contain editable report equations, tables and embedded images. Their pagination is handled by Word or Writer and may differ from the PDF. They are report snapshots: recalculation remains in the `.calc` source.

The source is intentionally plain text. Reuse a function or table, record assumptions beside inputs, and keep the source with its assets. The growing technical library is more valuable than a single exported document.

= Recover from common mistakes
- *Invalid expression:* check parentheses, separators, indices and the indicated calculation line.
- *Incompatible units:* compare dimensions, not just displayed numbers. Dividing two lengths produces a dimensionless ratio.
- *Plot preview unavailable:* check Data / arguments, units, array shapes and the active controls. Correct the data; do not try to Apply an invalid preview.
- *An include seems stale:* save the included file; it is read from disk.
- *A fresh lesson is missing after an update:* existing copies are preserved. Copy the installed tutorial examples into a fresh writable folder.
- *A function behaves differently after changing a parameter:* anonymous functions capture values at definition. A Plot Editor parameter can intentionally rebind a plotted expression when applied; ordinary previews preserve its captured context.

= Compatibility, licence and project direction
The engine implements a practical subset of MATLAB/Octave-style syntax; arbitrary external scripts, toolboxes, filesystem commands and every built-in function are not guaranteed to work unchanged. The Functions tree is the current in-app catalogue. SMath import preserves supported formulas, quantities and conditionals and provides notes for constructs needing review.

TRAME Math is an evolving open-source workflow project, authored by Paulo C. Ormonde for TRAMETOOLS Engenharia e Tecnologia. The application source is MIT licensed. Typst, Pandoc, Lazarus, Free Pascal, SynEdit, Poppler and the fonts retain their own licences; see About and the packaged third-party notices. Planned directions include 3D plots, tablet sketches and parametric drawings tied to calculation variables. They are not current features of this release.

#link("https://trametools/tm")[Project page] · #link("https://github.com/TrameGit/tramemath-app")[Source, issues and contributions] · #link("https://www.linkedin.com/in/paulo-ormonde-75354836/")[LinkedIn] · #link("https://trametools.com")[TRAMETOOLS]
