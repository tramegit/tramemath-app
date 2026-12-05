unit CalcVectorLayout;
{$mode objfpc}{$H+}
interface
function VectorLayoutPreamble:string;
implementation
function VectorLayoutPreamble:string;
begin
 Result:=
 '#let tm-has-vector-break(value) = {'+#10+
 '  if type(value) == content {'+#10+
 '    if value.func() == linebreak { return true }'+#10+
 '    return tm-has-vector-break(value.fields());'+#10+
 '  }'+#10+
 '  if type(value) == dictionary { return value.values().any(tm-has-vector-break) }'+#10+
 '  if type(value) == array { return value.any(tm-has-vector-break) }'+#10+
 '  false'+#10+
 '}'+#10+
 '#let tm-vector-frac(numerator, denominator) = {'+#10+
 '  if tm-has-vector-break(numerator) or tm-has-vector-break(denominator) {'+#10+
 '    math.lr(sym.paren.l + numerator + sym.paren.r) + math.thin + sym.div + math.thin + math.lr(sym.paren.l + denominator + sym.paren.r)'+#10+
 '  } else { math.frac(numerator, denominator) }'+#10+
 '}'+#10+
 '#let tm-vector-unary(name, body) = {'+#10+
 '  if tm-has-vector-break(body) { math.op(name) + math.lr(sym.paren.l + body + sym.paren.r) }'+#10+
 '  else if name == "sqrt" { math.sqrt(body) } else { math.abs(body) }'+#10+
 '}'+#10+
 '#let tm-vector-attach(body, exponent) = {'+#10+
 '  if tm-has-vector-break(body) { body + math.attach([], tr: exponent) }'+#10+
 '  else { math.attach(body, tr: exponent) }'+#10+
 '}'+#10+
 // A matrix row stays intact. All rows share measured column widths.
 '#let tm-matrix(rows, width, info: none) = {'+#10+
 '  if width == 0pt { return math.lr(sym.bracket.l + sym.bracket.r) }'+#10+
 '  let equation(body) = math.equation(block: false, math.display(body));'+#10+
 '  let cols = rows.first().len();'+#10+
 '  let widths = range(cols).map(col => calc.max(..rows.map(row => measure(equation(row.at(col))).width)));'+#10+
 '  let gap = measure(h(0.6em)).width;'+#10+
 '  let marker = calc.max(measure(equation(sym.bracket.l)).width, measure(text("↪")).width);'+#10+
 '  let bands = (); let start = 0; let used = 2 * marker + 2 * gap;'+#10+
 '  for col in range(cols) {'+#10+
 '    let extra = widths.at(col) + (if col > start { gap } else { 0pt });'+#10+
 '    if col > start and used + extra > width {'+#10+
 '      bands.push((start, col)); start = col; used = 2 * marker + 2 * gap; extra = widths.at(col);'+#10+
 '    }'+#10+
 '    used += extra;'+#10+
 '  }'+#10+
 '  bands.push((start, cols));'+#10+
 '  if rows.len() <= 12 and bands.len() == 1 { return math.mat(delim: "[", ..rows) }'+#10+
 '  let lines = ();'+#10+
 '  for (first, last) in bands {'+#10+
 '    if bands.len() > 1 { lines.push(($&$).body + text("cols " + str(first + 1) + "–" + str(last) + " / " + str(cols))) }'+#10+
 '    for (index, row) in rows.enumerate() {'+#10+
 '      let prefix = if index == 0 { sym.bracket.l } else { text("↪") };'+#10+
 '      let suffix = if index == rows.len() - 1 { sym.bracket.r } else { text("↪") };'+#10+
 '      let cells = range(first, last).map(col => box(width: widths.at(col), align(center, equation(row.at(col)))));'+#10+
 '      let tag = if info == none { [] } else { [#metadata((..info, row: index, first: first, last: last, cols: cols, widths: widths.slice(first, last), gap: gap, marker: marker))<tm-matrix-row>] };'+#10+
 '      lines.push(($&$).body + tag + box(width: marker, equation(prefix)) + h(gap) + cells.join(h(gap)) + h(gap) + box(width: marker, equation(suffix)));'+#10+
 '    }'+#10+
 '  }'+#10+
 // Start on a fresh math line: consecutive matrices must share one alignment point.
 '  linebreak() + lines.join(linebreak())'+#10+
 '}'+#10+
 '#let tm-vector-tag(info, first, last, total) = {'+#10+
 '  if info == none { return [] }'+#10+
 '  [#metadata((..info, kind: "vector", row: first - 1, first: 0, start: first, finish: last, total: total))<tm-matrix-row>]'+#10+
 '}'+#10+
 '#let tm-column-vector(items, width, info: none) = {'+#10+
 '  if width == 0pt { return math.lr(sym.bracket.l + sym.bracket.r) }'+#10+
 '  if items.len() <= 12 { return math.mat(delim: "[", ..items.map(item => (item,))) }'+#10+
 '  let rows = (); let continuation = text("↪");'+#10+
 '  for (index, item) in items.enumerate() {'+#10+
 '    let prefix = if index == 0 { sym.bracket.l } else { continuation + math.thin };'+#10+
 '    let suffix = if index == items.len() - 1 { sym.bracket.r } else { math.thin + continuation };'+#10+
 '    rows.push(tm-vector-tag(info, index + 1, index + 1, items.len()) + prefix + item + suffix);'+#10+
 '  }'+#10+
 '  rows.join(linebreak())'+#10+
 '}'+#10+
 '#let tm-vector(items, width, info: none) = {'+#10+
 '  let opening = sym.bracket.l; let closing = sym.bracket.r;'+#10+
 '  let separator = ($, thin$).body; let continuation = text("↪");'+#10+
 '  let equation(body) = math.equation(block: false, math.display(body));'+#10+
 '  let whole = math.lr(opening + items.join(separator) + closing);'+#10+
 // A zero budget is used only to measure the surrounding expression.
 '  if width == 0pt { return math.lr(opening + closing) }'+#10+
 '  if measure(equation(whole)).width <= width { return whole }'+#10+
 '  let rows = (); let row = opening; let count = 0; let first = 1;'+#10+
 '  for (index, item) in items.enumerate() {'+#10+
 '    let candidate = row + (if count > 0 { separator } else { [] }) + item;'+#10+
 '    let tail = if index == items.len() - 1 { closing } else { separator + continuation };'+#10+
 '    if count > 0 and measure(equation(candidate + tail)).width > width {'+#10+
 '      rows.push(tm-vector-tag(info, first, index, items.len()) + row + separator + continuation);'+#10+
 '      row = continuation + math.thin + item; count = 1; first = index + 1;'+#10+
 '    } else { row = candidate; count += 1 }'+#10+
 '  }'+#10+
 '  rows.push(tm-vector-tag(info, first, items.len(), items.len()) + row + closing);'+#10+
 // Keep line breaks in the math flow so Typst can paginate between rows.
 '  rows.join(linebreak())'+#10+
 '}'+#10+
 '#let tm-fit-vector(render, count, width) = {'+#10+
 '  let whole = render(100000pt);'+#10+
 '  if count == 0 or measure(math.equation(block: false, whole)).width <= width { return whole }'+#10+
 '  let surrounding = measure(math.equation(block: false, render(0pt))).width;'+#10+
 '  let budget = calc.max(1pt, (width - surrounding) / count);'+#10+
 '  let fitted = render(budget);'+#10+
 '  for attempt in range(8) {'+#10+
 '    let excess = measure(math.equation(block: false, fitted)).width - width;'+#10+
 '    if excess <= 0.1pt or budget <= 1pt { break }'+#10+
 '    budget = calc.max(1pt, budget - excess / count - 1pt); fitted = render(budget);'+#10+
 '  }'+#10+
 '  fitted'+#10+
 '}'+#10+
 '#let tm-inline-vector(render, count, width) = {'+#10+
 '  let body = tm-fit-vector(render, count, width);'+#10+
 '  if tm-has-vector-break(body) {'+#10+
 '    block(breakable: true, inset: (y: 2pt), math.equation(block: true, body))'+#10+
 '  } else { math.equation(block: false, body) }'+#10+
 '}'+#10+
 '#let tm-matrix-page-header(page) = context layout(size => {'+#10+
 '  let entries = query(<tm-matrix-row>).filter(entry => entry.location().page() == page);'+#10+
 '  let seen = (); let slots = (); let occupied = ();'+#10+
 '  for entry in entries {'+#10+
 '    let data = entry.value; let key = data.id + ":" + str(data.first);'+#10+
 '    if key in seen { continue }; seen.push(key);'+#10+
 '    let pos = entry.location().position();'+#10+
 '    if (data.row == 0 and data.first == 0 and page == 1) or pos.y > tm-margin-top + 54pt { continue }'+#10+
 '    let count = calc.max(1, calc.round(size.width / (data.region + 32pt)));'+#10+
 '    let slot = calc.min(count - 1, calc.max(0, calc.floor((pos.x - tm-margin-left) / (size.width / count))));'+#10+
 '    let slot-key = str(count) + ":" + str(slot); if slot-key in slots { continue }; slots.push(slot-key);'+#10+
 '    let area-left = slot * size.width / count; let area-right = (slot + 1) * size.width / count;'+#10+
 '    if occupied.any(area => area-left < area.at(1) and area-right > area.at(0)) { continue }; occupied.push((area-left, area-right));'+#10+
 '    let dx = calc.max(0pt, pos.x - tm-margin-left); let width = calc.min(data.region, size.width - dx);'+#10+
 '    let vector = data.at("kind", default: "") == "vector";'+#10+
 '    let last-index = if vector { calc.max(..entries.filter(item => item.value.id == data.id).map(item => item.value.finish)) } else { 0 };'+#10+
 '    let columns = if vector { () } else { range(data.first, data.last).map(col => box(width: data.widths.at(col - data.first), align(center, text("C" + str(col + 1))))) };'+#10+
 '    place(top + left, dx: dx, dy: tm-continuation-header-offset, box(width: width)['+#10+
 '      #set text(font: tm-header-font, size: tm-header-size, fill: tm-header-color)'+#10+
 '      #set par(leading: 0.3em)'+#10+
 '      #show math.equation: set text(fill: tm-header-color)'+#10+
 '      #(if vector and data.at("anonymous", default: false) { text("Vector") } else { math.equation(block: false, data.title) }) #h(0.3em) [#math.equation(block: false, data.units)] ↪'+#10+
 '      #linebreak()'+#10+
 '      #(if vector { text("Indices " + str(data.start) + "–" + str(last-index) + " / " + str(data.total)) } else { text("Columns " + str(data.first + 1) + "–" + str(data.last) + " / " + str(data.cols)) })'+#10+
 '      #(if not vector { linebreak(); box(width: data.marker) + h(data.gap) + columns.join(h(data.gap)) })'+#10+
 '    ])'+#10+
 '  }'+#10+
 '})'+#10+
 '#set page(background: align(top + left, context tm-running-header(() => tm-matrix-page-header(here().page()))))'+#10;
end;
end.
