-- Structural transformations only; formulas remain Pandoc Math nodes.
local function has_class(el, name)
  return el.classes:includes(name)
end
local function xml(s)
  return s:gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;'):gsub('"','&quot;')
end
local function bold(cells, count)
  for i, cell in ipairs(cells) do
    if i <= count then
      cell.contents = cell.contents:walk { Plain = function(p) return pandoc.Plain{pandoc.Strong(p.content)} end,
        Para = function(p) return pandoc.Para{pandoc.Strong(p.content)} end }
    end
  end
end
function Div(el)
  if has_class(el, 'tm-cover-start') then
    if FORMAT == 'docx' then return {} end
    return pandoc.RawBlock('opendocument','<text:p text:style-name="TMCoverStart"/>')
  elseif has_class(el, 'tm-pagebreak') then
    if FORMAT == 'docx' then return pandoc.RawBlock('openxml','<w:p><w:pPr><w:spacing w:before="0" w:after="0" w:line="1" w:lineRule="exact"/></w:pPr><w:r><w:br w:type="page"/></w:r></w:p>') end
    return pandoc.RawBlock('opendocument','<text:p text:style-name="TMPageBreak"/>')
  elseif has_class(el, 'tm-blank') then
    if FORMAT == 'docx' then return pandoc.RawBlock('openxml','<w:p><w:pPr><w:pStyle w:val="TMBlank"/></w:pPr></w:p>') end
    return pandoc.RawBlock('opendocument','<text:p text:style-name="TMBlank"/>')
  elseif has_class(el, 'tm-toc') then
    local title = el.attributes.title or 'Contents'
    local heading = pandoc.Para{pandoc.Strong{pandoc.Str(title)}}
    if FORMAT == 'docx' then
      return {heading, pandoc.RawBlock('openxml', '<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r><w:r><w:instrText xml:space="preserve"> TOC \\o "1-6" \\h \\z \\u </w:instrText></w:r><w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>Update the table of contents in your word processor.</w:t></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>')}
    end
    return pandoc.RawBlock('opendocument','<text:table-of-content text:name="TrameMathContents" text:protected="true"><text:table-of-content-source text:outline-level="6" text:use-outline-level="true"/><text:index-body><text:index-title text:name="TrameMathContentsTitle"><text:p>'..xml(title)..'</text:p></text:index-title></text:index-body></text:table-of-content>')
  elseif has_class(el, 'tm-parallel') or has_class(el, 'tm-cover-logos') then
    local n = #el.content
    if n == 0 then return {} end
    local row = '|' .. string.rep(' cell |', n)
    local line = '|' .. string.rep(' --- |', n)
    local t = pandoc.read(row .. '\n' .. line .. '\n' .. row, 'markdown').blocks[1]
    t.head.rows = {}
    for i, cell in ipairs(t.bodies[1].body[1].cells) do
      cell.contents = el.content[i].content
      local alignment = pandoc.AlignLeft
      if has_class(el, 'tm-cover-logos') and i == n then alignment = pandoc.AlignRight end
      t.colspecs[i] = {alignment, 1/n}
    end
    return t
  elseif has_class(el, 'tm-table') then
    local fixed_rows = math.max(1, tonumber(el.attributes['data-fixed-rows']) or 1)
    local fixed_cols = tonumber(el.attributes['data-fixed-cols']) or 0
    local widths, total = {}, 0
    for w in (el.attributes['data-widths'] or ''):gmatch('[^,]+') do
      widths[#widths+1] = tonumber(w) or 1; total = total + widths[#widths]
    end
    return el.content:walk{Table = function(t)
      if total > 0 and #widths == #t.colspecs then
        for i, spec in ipairs(t.colspecs) do t.colspecs[i] = {spec[1], widths[i]/total} end
      end
      local body = t.bodies[1]
      while #t.head.rows < fixed_rows and #body.body > 0 do
        t.head.rows:insert(table.remove(body.body, 1))
      end
      for _, row in ipairs(t.head.rows) do bold(row.cells, #row.cells) end
      for _, b in ipairs(t.bodies) do
        b.row_head_columns = math.min(fixed_cols, #t.colspecs)
        for _, row in ipairs(b.body) do bold(row.cells, fixed_cols) end
      end
      return t
    end}
  end
end

function Span(el)
  if has_class(el, 'tm-linebreak') then return pandoc.LineBreak() end
end

-- Populate a readable outline cache without needing an office installation.
-- Native TOC fields remain available for recalculating page numbers in the editor.
function Pandoc(doc)
  local offset = tonumber(pandoc.utils.stringify(doc.meta['tm-offset'] or '0')) or 0
  local entries, counters = {}, {offset,0,0,0,0,0}
  doc:walk{Header=function(h)
    counters[h.level] = counters[h.level] + 1
    for i=h.level+1,6 do counters[i]=0 end
    local number = {}
    for i=1,h.level do number[#number+1]=tostring(counters[i]) end
    local prefix = doc.meta['tm-unnumbered'] and '' or table.concat(number,'.') .. ' '
    entries[#entries+1]=prefix .. pandoc.utils.stringify(h.content)
  end}
  return doc:walk{RawBlock=function(b)
    if b.format == 'openxml' and b.text:find(' TOC ',1,true) then
      local cache={}
      for _, entry in ipairs(entries) do cache[#cache+1]='<w:r><w:t xml:space="preserve">'..xml(entry)..'</w:t></w:r><w:r><w:br/></w:r>' end
      local old='<w:r><w:t>Update the table of contents in your word processor.</w:t></w:r>'
      local start=b.text:find(old,1,true)
      if start then return pandoc.RawBlock('openxml',b.text:sub(1,start-1)..table.concat(cache)..b.text:sub(start+#old)) end
    elseif b.format == 'opendocument' and b.text:find('<text:table-of-content ',1,true) then
      local cache={}
      for _, entry in ipairs(entries) do cache[#cache+1]='<text:p>'..xml(entry)..'</text:p>' end
      local finish=b.text:find('</text:index-body>',1,true)
      if finish then return pandoc.RawBlock('opendocument',b.text:sub(1,finish-1)..table.concat(cache)..b.text:sub(finish)) end
    end
  end}
end


function CodeBlock(el)
  if not has_class(el,'tmcode') then return end
  local rows = {}
  for line in (el.text .. '\n'):gmatch('(.-)\n') do
    local text = xml(line:gsub('\t','    '))
    if FORMAT == 'docx' then
      rows[#rows+1] = '<w:p><w:pPr><w:shd w:fill="EEEEEE"/><w:spacing w:before="0" w:after="0"/></w:pPr><w:r><w:rPr><w:rFonts w:ascii="DejaVu Sans Mono" w:hAnsi="DejaVu Sans Mono"/><w:color w:val="111111"/></w:rPr><w:t xml:space="preserve">' .. text .. '</w:t></w:r></w:p>'
    else
      text = text:gsub(' +',function(s) return '<text:s text:c="' .. #s .. '"/>' end)
      rows[#rows+1] = '<text:p text:style-name="TMCode">' .. text .. '</text:p>'
    end
  end
  return pandoc.RawBlock(FORMAT == 'docx' and 'openxml' or 'opendocument',table.concat(rows))
end
