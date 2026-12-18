"""End-to-end test of document directives, unit conversion and safe Octave import."""
import shutil
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile

binary = Path(__file__).resolve().parents[1] / 'bin'
cli = binary / 'calccli'

def run(*args):
    return subprocess.run(args, check=True, capture_output=True, text=True).stdout

with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    (root / 'shared.calc').write_text('''# Shared data
**Inputs** from another worksheet.
>>
forceValue = 2.5 % kN % Applied force
spanValue = 300cm
<<
''')
    sheet = root / 'document.calc'
    sheet.write_text('''---
decimals: 2
---
@symbology
@include "shared.calc"
@decimals 4
>>
momentValue = forceValue * spanValue % kN*m % Design moment
ratioValue = spanValue / 100cm
<<
@decimals
>> 1/3 <<
>> code
  twiceMoment = 2 * momentValue;
<<
>> twiceMoment % kN*m % <<
''')
    typ = root / 'document.typ'
    run(cli, sheet, typ)
    pdf = root / 'document.pdf'
    run(binary / 'typst', 'compile', typ, pdf)
    text = run('pdftotext', '-layout', pdf, '-')
    assert text.index('momentValue') < text.index('Shared data')
    assert '7.5000' in text and '0.33' in text and '0.3333' not in text
    assert 'twiceMoment' in text and 'Applied force' in text
    for fmt, name in [('docx','word/document.xml'),('odt','content.xml')]:
        out = root / ('document.'+fmt)
        run(cli,sheet,out)
        with ZipFile(out) as archive:
            xml = archive.read(name)
            assert all(word in xml for word in (b'Shared data', b'twiceMoment', b'momentValue'))
    script = root / 'test_script.m'
    run(cli, sheet, script)
    assert 'input multiplied' in script.read_text() and 'display unit only' in script.read_text()
    if shutil.which('octave-cli'):
        run('octave-cli','-qf','--eval',f"run('{script}'); assert(momentValue == 7500 && ratioValue == 3 && twiceMoment == 15000);")
    imported = root / 'imported.calc'
    run(cli,'--import-octave',script,imported)
    assert '>> source' in imported.read_text()
    run(cli,imported,typ)
    assert 'twiceMoment' in typ.read_text()
    for invalid in ('@include "document.calc"', '@include "../outside.calc"', '@decimals 13', '>>\n@include "shared.calc"\n<<'):
        sheet.write_text(invalid)
        assert subprocess.run([cli,sheet,typ],capture_output=True).returncode != 0
    print('Document directives, mixed includes, Office export and Octave round trip passed.')

    # Preview and exported PDF share the same Typst layout.
    import re
    from xml.etree import ElementTree as ET
    shutil.copy(binary.parent / 'examples' / 'btn1.png',root / 'image.png')
    positions = ['left','center','right']
    sheet.write_text(''.join(f"![Marker](image.png){{width=25%; align='{pos}'}}\n" for pos in positions))
    run(cli,sheet,typ)
    run(binary/'typst','compile',typ,pdf)
    bbox = run('pdftotext','-bbox',pdf,'-')
    x = [float(v) for v in re.findall(r'<word xMin="([\d.]+)"[^>]*>Marker</word>',bbox)]
    assert len(x)==3 and x[0]+100<x[1]<x[2]-100 and abs(x[0]+x[2]-2*x[1])<1, x
    for fmt, prefix, prop in [('docx','word/','jc'),('odt','','paragraph-properties')]:
        out = root / ('aligned.'+fmt)
        run(cli,sheet,out)
        with ZipFile(out) as archive:
            styles = ET.fromstring(archive.read(prefix+'styles.xml'))
            body = archive.read('word/document.xml' if prefix else 'content.xml')
            for pos in positions:
                key = 'TMImage'+pos
                assert key.encode() in body
                style = next(item for item in styles.findall('.//{*}style') if key in item.attrib.values())
                assert pos in style.find('.//{*}'+prop).attrib.values()
    print('Image alignment passed in PDF, DOCX and ODT.')

    sheet.write_text("""@nosub
>>
K = [1 -2; -2 4] % kN/m % Stiffness
a = 37
b = a*2
<<
@sub
>> c = a*3 <<
@nosub
>> d = a*4 <<
""")
    for flags in ([], ['--substitute']):
        run(cli, sheet, typ, *flags)
        assert typ.read_text().count('#tm-matrix(') == 1
        run(binary/'typst', 'compile', typ, pdf)
        text = run('pdftotext', '-layout', pdf, '-')
        assert text.count('(37)') == 1 and '(37)' in next(line for line in text.splitlines() if '111' in line)
        for fmt in ['docx','odt']:
            out = root / ('blocks.'+fmt)
            run(cli, sheet, out, *flags)
            with ZipFile(out) as z:
                files = ['word/document.xml'] if fmt=='docx' else [f for f in z.namelist() if f.endswith('/content.xml')]
                values = [v.strip() for f in files for v in ET.fromstring(z.read(f)).itertext()]
                assert values.count('37')==2 and values.count('111')==1, (fmt,values)
    print('Matrix definitions and substitution switches passed with both global defaults.')
