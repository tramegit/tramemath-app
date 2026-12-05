"""Inspect native Office containers, independently of their visual rendering.

Developer test only. The Pascal application and its exporters do not use Python.
"""
import sys, zipfile, posixpath
from pathlib import Path
from xml.etree import ElementTree as ET
root = Path(sys.argv[1] if len(sys.argv) > 1 else '/tmp/tramemath-office-regression')
ns = dict(w='http://schemas.openxmlformats.org/wordprocessingml/2006/main',
          m='http://schemas.openxmlformats.org/officeDocument/2006/math',
          rel='http://schemas.openxmlformats.org/package/2006/relationships',
          math='http://www.w3.org/1998/Math/MathML',
          text='urn:oasis:names:tc:opendocument:xmlns:text:1.0',
          table='urn:oasis:names:tc:opendocument:xmlns:table:1.0',
          style='urn:oasis:names:tc:opendocument:xmlns:style:1.0')
with zipfile.ZipFile(root/'fixture.docx') as z:
    entries = set(z.namelist())
    for name in entries:
        if name.endswith(('.xml', '.rels')): ET.fromstring(z.read(name))
    doc = ET.fromstring(z.read('word/document.xml'))
    text = ''.join(doc.itertext())
    assert 'PRIVATE_COMMENT' not in text and 'PRIVATE_VALUE' not in text
    for value in ['Maximum moment','Included modulus','Condition OK','Table caption','PNG caption','SVG caption','Custom Contents']:
        assert value in text, value
    assert ':::' not in text, 'Internal Markdown directives leaked into the document'
    assert len(doc.findall('.//m:oMath', ns)) == 11
    for kind in ['f','rad','sSub','sSup','m']:
        assert doc.findall('.//m:'+kind, ns), 'Missing editable equation structure: '+kind
    mathtext=''.join(n.text or '' for n in doc.findall('.//m:t',ns))
    for value in ['kN','mm','GPa','α']: assert value in mathtext,value
    inline = [p for p in doc.findall('.//w:p',ns) if 'Inline area:' in ''.join(p.itertext())]
    assert 'Inline area: ' in ''.join(n.text or '' for n in inline[0].findall('.//w:t',ns)) and ' continues here.' in ''.join(n.text or '' for n in inline[0].findall('.//w:t',ns)), 'Inline whitespace lost'
    assert any('Before bold after.' in ''.join(n.text or '' for n in p.findall('.//w:t',ns)) for p in doc.findall('.//w:p',ns)), 'Formatting whitespace lost'
    assert len(inline)==1 and inline[0].find('m:oMath',ns) is not None and 'continues here.' in ''.join(inline[0].itertext())
    tables=doc.findall('.//w:tbl',ns)
    data=next(t for t in tables if 'Second header' in ''.join(t.itertext()))
    widths=[int(e.attrib['{'+ns['w']+'}w']) for e in data.findall('w:tblGrid/w:gridCol',ns)]
    assert abs(widths[1]/widths[0]-2)<0.01, widths
    assert len(data.findall('.//w:tblHeader',ns))==2, 'Fixed header rows not preserved'
    assert len([n for n in entries if n.startswith('word/media/')])>=3
    assert 'word/tm-header.xml' in entries
    assert 'Engineering header' in z.read('word/tm-header.xml').decode()
    assert 'Calculation footer' in z.read('word/tm-footer.xml').decode()
    for name in entries:
        if not name.endswith('.rels'): continue
        rels=ET.fromstring(z.read(name))
        directory=posixpath.dirname(posixpath.dirname(name))
        for rel in rels:
            if rel.attrib.get('TargetMode')=='External': continue
            target=posixpath.normpath(posixpath.join(directory,rel.attrib['Target']))
            assert target in entries,(name,target)
    types=ET.fromstring(z.read('[Content_Types].xml'))
    for key in ['Extension','PartName']:
        values=[n.attrib[key] for n in types if key in n.attrib]
        assert len(values)==len(set(values)), 'Duplicate package content type'
    order=['headerReference','footerReference','footnotePr','endnotePr','type','pgSz','pgMar','paperSrc','pgBorders','lnNumType','pgNumType','cols','formProt','vAlign','noEndnote','titlePg','textDirection','bidi','rtlGutter','docGrid','printerSettings','sectPrChange']
    section=doc.find('.//w:sectPr',ns)
    ranks=[order.index(e.tag.split('}')[-1]) for e in section]
    assert ranks==sorted(ranks), 'Invalid Word section property order'
with zipfile.ZipFile(root/'fixture.odt') as z:
    assert z.infolist()[0].filename=='mimetype' and z.infolist()[0].compress_type==0
    entries=set(z.namelist())
    for name in entries:
        if name.endswith('.xml'): ET.fromstring(z.read(name))
    content=ET.fromstring(z.read('content.xml'))
    text=''.join(content.itertext())
    for value in ['Maximum moment','Included modulus','Condition OK','Table caption','PNG caption','SVG caption','Custom Contents']:
        assert value in text,value
    assert 'PRIVATE_COMMENT' not in text and 'PRIVATE_VALUE' not in text and ':::' not in text
    formulas=[ET.fromstring(z.read(n)) for n in entries if n.startswith('Formula-') and n.endswith('/content.xml')]
    assert len(formulas)==11,'Missing native MathML objects'
    for kind in ['mfrac','msub','msup','msqrt','mtable']:
        assert any(e.findall('.//math:'+kind,ns) for e in formulas),kind
    assert len([n for n in entries if n.startswith('Pictures/')])>=3
    assert 'Engineering header' in z.read('styles.xml').decode()
    assert 'Calculation footer' in z.read('styles.xml').decode()
    styles=ET.fromstring(z.read('styles.xml'))
    toc=content.find('.//text:index-body',ns)
    assert toc is not None and len(toc.findall('text:p',ns))>0, 'Missing cached ODT outline'
    masters=styles.findall('.//style:master-page',ns)
    standard=next(m for m in masters if m.attrib['{'+ns['style']+'}name']=='Standard')
    assert len(standard.findall('style:footer',ns))==1, 'Duplicate ODT footer'
    assert 'Calculation footer' in ''.join(standard.find('style:footer',ns).itertext())
    assert all(e.attrib.get('{'+ns['style']+'}num-format')=='1' for e in styles.findall('.//text:outline-level-style',ns)), 'Missing ODT heading numbering'
    fonts=styles.find('{urn:oasis:names:tc:opendocument:xmlns:office:1.0}font-face-decls')
    names=[f.attrib['{'+ns['style']+'}name'] for f in fonts]
    assert len(names)==len(set(names)),'Duplicate ODT font declarations'
print('DOCX/ODT structures passed: editable fractions, roots, powers, subscripts, Greek symbols and matrices; inline flow; table widths/headers; embedded images; running matter; package integrity.')
