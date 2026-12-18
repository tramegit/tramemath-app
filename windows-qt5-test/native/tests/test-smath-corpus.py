#!/usr/bin/env python3
"""Run the 18 supplied worksheets through the production import and render paths."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor,as_completed
import argparse,subprocess,json,hashlib,xml.etree.ElementTree as ET,collections,base64
ROOT=Path(__file__).resolve().parents[2]
NAMES=['cantoneira-dupla','cantoneira-dupla-cruz','cantoneira-simples','cantoneira-simples3d','cantoneira-simples-centrada','cantoneira-simples-espacial','cantoneira-simples-tracao-solda','compressao-I','compressao-I-soldado','compressao-tubo','compressao-U-laminado','ctubo-2008','flexo-I-laminado','flexo-I-soldado','haste-compressao','PERFIL-U-LAMINADO-FLEXAO','tubo-completo','tubo-completo-2024']
p=argparse.ArgumentParser();p.add_argument('--source-dir',type=Path,default=Path('/home/paulo/Documents/IPOS/IPOS-T12/planilhas'));p.add_argument('--output',type=Path,default=ROOT/'validation/smath-18');a=p.parse_args()
out=a.output.resolve();converted=out/'converted';pdfs=out/'pdf';converted.mkdir(parents=True,exist_ok=True);pdfs.mkdir(exist_ok=True)
def run(args):
 r=subprocess.run([str(v) for v in args],capture_output=True,text=True,timeout=90)
 if r.returncode:raise RuntimeError(r.stdout+r.stderr)
 return r.stdout+r.stderr
records=[]
for name in NAMES:
 source=a.source_dir/(name+'.sm');dest=converted/(name+'.calc');raw=source.read_bytes();record=dict(name=name,source=str(source),sha256=hashlib.sha256(raw).hexdigest())
 try:
  # These destinations are test outputs owned by this script; source files are never written.
  if dest.exists():dest.unlink()
  run([ROOT/'native/bin/calccli','--import-smath',source,dest]);record.update(ok=True,message='Imported successfully')
  xml=ET.fromstring(raw)
  for el in xml.iter():el.tag=el.tag.split('}')[-1]
  images=[]
  for node in xml.iter('picture'):
   payload=base64.b64decode(node.find('raw').text);filename='smath-image-'+hashlib.sha1(payload).hexdigest()+'.png'
   if (converted/filename).read_bytes()!=payload:raise RuntimeError('Embedded image content differs')
   images.append(filename)
  record.update(regions=len(list(xml.iter('region'))),results=len(list(xml.iter('result'))),images=images,source_unchanged=hashlib.sha256(source.read_bytes()).hexdigest()==record['sha256'])
 except Exception as e:record.update(ok=False,message=str(e))
 records.append(record);print(name,'IMPORTED' if record['ok'] else record['message'],flush=True)
(out/'current-results.json').write_text(json.dumps(records,ensure_ascii=False,indent=2))
def render(r):
 if not r['ok']:return r
 name=r['name'];build=converted/'.calc-build'/name;build.mkdir(parents=True,exist_ok=True)
 try:
  run([ROOT/'native/bin/calccli',converted/(name+'.calc'),build/'document.typ'])
  log=run([ROOT/'native/bin/typst','compile','--root',converted,build/'document.typ',pdfs/(name+'.pdf')])
  info=run(['pdfinfo',pdfs/(name+'.pdf')]);pages=int(next(line.split(':',1)[1] for line in info.splitlines() if line.startswith('Pages:')))
  r.update(pdf_ok=True,pages=pages,render_log=log)
 except Exception as e:r.update(pdf_ok=False,render_error=str(e))
 print(name,'PDF OK' if r['pdf_ok'] else r['render_error'],flush=True);return r
with ThreadPoolExecutor(max_workers=3) as pool:
 rendered={r['name']:r for r in pool.map(render,records)}
records=[rendered[n] for n in NAMES]
(out/'current-results.json').write_text(json.dumps(records,ensure_ascii=False,indent=2))
print('Imported:',sum(r['ok'] for r in records),'Rendered:',sum(r.get('pdf_ok',False) for r in records),'Pages:',sum(r.get('pages',0) for r in records))
