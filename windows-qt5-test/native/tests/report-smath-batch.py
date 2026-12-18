#!/usr/bin/env python3
"""Summarize the production import, saved-result audit and PDF checks."""
from pathlib import Path
import csv,json,collections,hashlib,xml.etree.ElementTree as ET
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'validation/smath-18'
current=json.loads((OUT/'current-results.json').read_text());initial=json.loads((OUT/'initial-results.json').read_text())
checks=[json.loads(line) for line in (OUT/'cache-results.jsonl').read_text().splitlines()]
layout=json.loads((OUT/'layout-results.json').read_text());warnings=json.loads((OUT/'source-warnings.json').read_text())
for warning in warnings:
 record=next(r for r in current if r['name']==warning['file']);xml=ET.parse(record['source']).getroot()
 for n in xml.iter():n.tag=n.tag.split('}')[-1]
 warning['references']=[dict(region=i,top=reg.get('top'),symbol=e.text) for i,reg in enumerate(xml.iter('region'),1) for e in reg.findall('math/input/e') if e.text in warning['undefined_symbols']]
(OUT/'source-warnings.json').write_text(json.dumps(warnings,ensure_ascii=False,indent=2))
counts=collections.Counter(r['file'] for r in checks);passed=collections.Counter(r['file'] for r in checks if r['match'])
with (OUT/'results.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['file','initial_import','current_import','cache_checks','cache_matches','embedded_images','pdf_pages','pdf_ok','layout_off_page_words','source_warning'])
 for r in current:
  before=next(x for x in initial if x['name']==r['name']);lay=next(x for x in layout if x['file']==r['name']);warn=next((x for x in warnings if x['file']==r['name']),None)
  w.writerow([r['name']+'.sm',before['ok'],r['ok'],counts[r['name']+'.calc'],passed[r['name']+'.calc'],len(r['images']),r['pages'],r['pdf_ok'],len(lay['overflow']),','.join(warn['undefined_symbols']) if warn else ''])
lines=['TrameMath - SMath import validation','Date: 2026-12-03','',
 'Scope: the 18 worksheets supplied by the user. Original files were read only.',
 f"Previous packaged importer: {sum(r['ok'] for r in initial)}/18 imported.",
 f"Updated production importer: {sum(r['ok'] for r in current)}/18 imported.",
 f"PDF compilation: {sum(r['pdf_ok'] for r in current)}/18; {sum(r['pages'] for r in current)} total pages.",
 f"Cached-result comparison: {sum(r['match'] for r in checks)}/{len(checks)} passed ({sum('actual_text' not in r for r in checks)} numeric and {sum('actual_text' in r for r in checks)} text results).",
 f"Embedded images: {sum(len(r['images']) for r in current)} references; {len({n for r in current for n in r['images']})} unique PNGs; decoded bytes preserved exactly.",
 'PDF review: all pages rasterized and contact sheets inspected; no text words beyond the page-edge safety check.',
 '', 'Importer changes:',
 '- SMath row/column vectors (mat) used in min/max; unverified general 2D ordering still raises an explicit error.',
 '- Base64 PNG extraction with stable content-based filenames and collision protection.',
 '- Transactional destination creation; original .sm and pre-existing destination assets are preserved.',
 '- Forward dependencies resolved without renaming or changing source formulas; hidden source-region markers enable audits.',
 '- SMath scalar additive zero compatibility is explicitly saved as smath_zero: true. It affects exact zero terms only; ordinary documents retain strict dimensional checks.',
 '- round(value, decimal_places) translated to supported operations.',
 '- Redundant grouping removed while retaining operator associativity; all cached values rechecked after the change.',
 '', 'Source issue requiring review:',
 'PERFIL-U-LAMINADO-FLEXAO.sm references undefined symbol lambda-vp (Greek spelling: λvp) in four conditional branches. λpv is defined elsewhere and may be the intended name, but it was NOT substituted automatically.',
 'The current inputs do not execute those branches. The converted file preserves the symbol and displays a warning. Changed inputs may expose an undefined-variable error.',
 '', 'Per-file results: import / cached matches / PNG references / PDF pages']
for r in current:lines.append(f"{r['name']}.sm: {'OK' if r['ok'] else 'FAIL'} / {passed[r['name']+'.calc']}/{counts[r['name']+'.calc']} / {len(r['images'])} / {r['pages']}")
lines+=['','Method and limits:',
 'The comparison uses numeric/text results cached in the SMath XML, at each mathematical region, including intermediate redefinitions. SMath Studio itself was not launched.',
 'Numeric tolerances follow the per-region decimalPlaces setting or worksheet precision, with scientific exponents and output-unit scales included. Untyped cached zeros are accepted with unspecified dimensions, consistent with the source representation.',
 'The checks cover the supplied input values and executed branches; they do not validate every possible input combination or independently verify engineering design rules.',
 'The original page layout is reflowed into TrameMath reports; this is not a pixel-for-pixel SMath layout reproduction.',
 '', 'Artifacts:', 'converted/: 18 editable .calc files and their PNG assets.', 'pdf/: 18 rendered reports.', 'results.csv: per-file summary.', 'cache-results.jsonl: all 661 comparisons in SI, including tolerances.', 'cache-checks.tsv: audit expressions and source region IDs.', 'source-warnings.json: undefined symbol locations.',
 '', 'Reproduction from repository root:', 'python3 native/tests/test-smath-corpus.py', 'python3 native/tests/audit-smath-batch.py', 'fpc -Fu./native/src -FU./native/build -FE./native/bin native/tests/auditsmath.pas', 'native/bin/auditsmath validation/smath-18/cache-checks.tsv validation/smath-18/converted validation/smath-18/cache-results.jsonl',
 '', 'The application manual and Debian packages were not regenerated.']
(OUT/'REPORT.txt').write_text('\n'.join(lines)+'\n')
assert len(checks)==661 and all(x['match'] for x in checks)
assert all(hashlib.sha256(Path(x['source']).read_bytes()).hexdigest()==x['sha256'] for x in initial)
print('Report written; original source hashes confirmed.')
