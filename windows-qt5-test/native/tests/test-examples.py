#!/usr/bin/env python3
"""Calculate and compile every example, without changing worksheets or release assets."""
import argparse, concurrent.futures, hashlib, json, pathlib, subprocess, time, shutil
from xml.etree import ElementTree as ET
ROOT=pathlib.Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--output',type=pathlib.Path,default=pathlib.Path('/tmp/tramemath-example-audit'));p.add_argument('--filter',default='');p.add_argument('--jobs',type=int,default=2);args=p.parse_args()
EXAMPLES=ROOT/'native/examples'; OUT=args.output.resolve(); OUT.mkdir(parents=True,exist_ok=True)
WORK=OUT/'workspace'; shutil.copytree(EXAMPLES,WORK,dirs_exist_ok=True,ignore=shutil.ignore_patterns('.calc-build','*.bak','*.lps'))
files=sorted(f for f in EXAMPLES.rglob('*.calc') if '.calc-build' not in f.parts and args.filter in str(f.relative_to(EXAMPLES)))
hashes={str(f):hashlib.sha256(f.read_bytes()).hexdigest() for f in files}
def run(cmd):
 try:
  r=subprocess.run([str(x) for x in cmd],text=True,capture_output=True,timeout=120)
  return r.returncode,r.stdout+r.stderr
 except subprocess.TimeoutExpired as e:return 124,'Timed out: '+str(cmd)
def check(task):
 original,values=task; rel=original.relative_to(EXAMPLES); file=WORK/rel; folder=file.parent/'.calc-build'/(rel.stem+('-substitute' if values else '-normal')); folder.mkdir(parents=True,exist_ok=True)
 typ=folder/'document.typ';pdf=folder/'document.pdf'; start=time.monotonic();page_count=0
 cmd=[ROOT/'native/bin/calccli',file,typ]+(['--substitute'] if values else [])
 code,log=run(cmd); stage='calculation'
 if not code:
  stage='typst';code,log=run([ROOT/'native/bin/typst','compile','--diagnostic-format','short','--root',file.parent,typ,pdf])
 if not code:
  stage='pdf';code,info=run(['pdfinfo',pdf]);log+=info
  if not code:
   code,text=run(['pdftotext','-layout',pdf,folder/'document.txt']);log+=text
   if not code:
    stage='page bounds'; code,bounds_log=run(['pdftotext','-bbox',pdf,folder/'bounds.html']);log+=bounds_log
    if not code:
     pages=ET.parse(folder/'bounds.html').findall('.//{http://www.w3.org/1999/xhtml}page')
     page_count=len(pages)
     if not pages:code=1;log+='No PDF pages were produced.'
     for no,page in enumerate(pages,1):
      width=float(page.attrib['width']);height=float(page.attrib['height'])
      for word in page.findall('.//{http://www.w3.org/1999/xhtml}word'):
       b={k:float(v) for k,v in word.attrib.items()}
       if b['xMin'] < -1 or b['yMin'] < -1 or b['xMax']>width+1 or b['yMax']>height+1:
        code=1;log+=f'\nPage {no}: text exceeds sheet bounds: {word.text} {b}'
 (folder/'test.log').write_text(log)
 result=dict(file=str(rel),substitute=values,status='FAIL' if code else 'PASS',stage=stage,pages=page_count,seconds=round(time.monotonic()-start,3),output=str(folder),diagnostic=log[:3000] if code else '')
 print(result['status'],rel,'substitute' if values else 'normal',stage,log[:300] if code else '',flush=True)
 return result
with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:results=list(pool.map(check,[(f,v) for f in files for v in (False,True)]))
for f,h in hashes.items():
 if hashlib.sha256(pathlib.Path(f).read_bytes()).hexdigest()!=h:raise RuntimeError('Example source changed: '+f)
(OUT/'results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2))
failed=[r for r in results if r['status']=='FAIL']; print(f'{len(files)} worksheets, {len(results)} render checks, {len(failed)} failures. Report: {OUT}/results.json')
raise SystemExit(bool(failed))
