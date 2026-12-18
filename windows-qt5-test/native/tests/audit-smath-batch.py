#!/usr/bin/env python3
"""Development-only SMath cache audit; the application remains Pascal-only."""
from pathlib import Path
import re,json,xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'validation/smath-18'
records=json.loads((OUT/'current-results.json').read_text())
rows=[];warnings=[]

def parse(node):
 stack=[]
 for e in node:
  kind=e.get('type'); text=e.text or ''
  if kind=='bracket':continue
  if kind in ('operator','function'):
   n=int(e.get('args'));args=stack[-n:];del stack[-n:];stack.append((kind,text,args))
  else:stack.append((('unit' if e.get('style')=='unit' else 'string' if e.get('style')=='string' else 'atom'),text,[]))
 if len(stack)!=1:raise ValueError(stack)
 return stack[0]

def expr(a,names):
 kind,s,args=a
 if kind in ('atom','unit'):
  if kind=='unit':return s
  try:float(s);return s
  except ValueError:return 'pi' if s=='π' else names.get(s,s)
 if kind=='string':return '"'+s.replace('"','""')+'"'
 if s==':':return expr(args[0],names)
 if s=='mat':
  r,c=map(lambda t:int(t[1]),args[-2:]);return '['+(';' if c==1 else ',').join(expr(t,names) for t in args[:-2])+']'
 if kind=='function':
  if s=='round' and len(args)==2:return '(round(('+expr(args[0],names)+')*10^('+expr(args[1],names)+'))/10^('+expr(args[1],names)+'))'
  return s+'('+','.join(expr(t,names) for t in args)+')'
 op={'≤':'<=','≥':'>=','≠':'~=','=':'=='}.get(s,s)
 if len(args)==1:return '('+op+expr(args[0],names)+')'
 return '('+expr(args[0],names)+op+expr(args[1],names)+')'

def tolerance(a,places):
 """Replace the rounded mantissa, keeping exact scientific scale/units."""
 kind,s,args=a
 if kind=='atom':return ('atom',str(.5*10**(-places)),[])
 if not args:return a
 return (kind,s,[tolerance(args[0],places),*args[1:]])

def symbols(a,defined,referenced):
 k,s,args=a
 if s==':' and k=='operator':defined.add(args[0][1]);symbols(args[1],defined,referenced);return
 if k=='atom':
  try:float(s)
  except ValueError:
   if s not in ('π','pi','true','false'):referenced.add(s)
 for arg in args:symbols(arg,defined,referenced)

for record in records:
 if not record['ok']:continue
 name=record['name'];calc=(OUT/'converted'/f'{name}.calc').read_text()
 mapping=dict(re.findall(r'^- `([^`]+)` -> `([^`]+)`$',calc,re.M))
 root=ET.parse(record['source']).getroot()
 for e in root.iter():e.tag=e.tag.split('}')[-1]
 precision=int(root.findtext('settings/calculation/precision','4'))
 defined=set();referenced=set()
 for index,region in enumerate(root.iter('region'),1):
  math=region.find('math')
  if math is None:continue
  a=parse(math.find('input'));symbols(a,defined,referenced)
  result=math.find('result')
  if result is None:continue
  cached=parse(result);contract=math.find('contract')
  units=expr(parse(contract),{}) if contract is not None else '1'
  istext=cached[0]=='string'; places=int(math.get('decimalPlaces',precision))
  rows.append([f'{name}.calc',str(index),expr(a,mapping),cached[1] if istext else expr(cached,{}),units, '0' if istext else expr(tolerance(cached,places),{}),'text' if istext else 'number',region.get('top','')])
 if referenced-defined:warnings.append({'file':name,'undefined_symbols':sorted(referenced-defined)})
(OUT/'cache-checks.tsv').write_text('\n'.join('\t'.join(r) for r in rows)+'\n')
(OUT/'source-warnings.json').write_text(json.dumps(warnings,ensure_ascii=False,indent=2))
print(f'{len(rows)} cached results selected; source warnings: {warnings}')
