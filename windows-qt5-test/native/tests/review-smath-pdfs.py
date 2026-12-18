from pathlib import Path
import subprocess,json,xml.etree.ElementTree as E,concurrent.futures
root=Path('validation/smath-18');rows=json.loads((root/'current-results.json').read_text())
def review(r):
 stem=r['name'];folder=root/'previews'/stem;folder.mkdir(exist_ok=True)
 for old in folder.glob('page-*.png'):old.unlink()
 subprocess.run(['pdftoppm','-scale-to','600','-png',str(root/'pdf'/(stem+'.pdf')),str(folder/'page')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
 pages=sorted(folder.glob('page-*.png'))
 subprocess.run(['montage',*[str(p) for p in pages],'-thumbnail','240x340','-tile','3x','-geometry','+6+6',str(folder/'contact.png')],check=True)
 bbox=folder/'text.html';subprocess.run(['pdftotext','-bbox',str(root/'pdf'/(stem+'.pdf')),str(bbox)],check=True,stderr=subprocess.PIPE)
 xml=E.parse(bbox).getroot();overflow=[]
 for pn,page in enumerate([x for x in xml.iter() if x.tag.endswith('page')],1):
  width=float(page.get('width'))
  for word in page:
   if word.tag.endswith('word') and (float(word.get('xMax'))>width-15 or float(word.get('xMin'))<10):overflow.append(dict(page=pn,text=word.text,xmin=word.get('xMin'),xmax=word.get('xMax')))
 return dict(file=stem,pages=r['pages'],overflow=overflow)
with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool: results=list(pool.map(review,rows))
(root/'layout-results.json').write_text(json.dumps(results,ensure_ascii=False,indent=2))
print([(r['file'],len(r['overflow'])) for r in results])
