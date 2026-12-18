from pathlib import Path
import subprocess,re,sys
root=Path(sys.argv[1])
objdump='/tmp/tm-win-tools/root/usr/bin/x86_64-w64-mingw32-objdump'
files={x.name.lower():x for x in root.rglob('*') if x.suffix.lower() in {'.dll','.exe'}}
outs={n:subprocess.check_output([objdump,'-p',str(p)],text=True,errors='replace') for n,p in files.items()}
exports={}
for n,s in outs.items():
 if '[Ordinal/Name Pointer] Table' in s:
  tail=s.split('[Ordinal/Name Pointer] Table',1)[1].split('\n\n',1)[0]
  exports[n]=set(re.findall(r'^\s*\[\s*\d+\]\s+(\S+)',tail,re.M))
missing=[]; checks=0
for n,s in outs.items():
 if 'The Import Tables' not in s: continue
 s=s.split('The Import Tables',1)[1].split('The Export Tables',1)[0].split('The Function Table',1)[0]
 parts=re.split(r'DLL Name:\s*(\S+)',s)
 for dep,body in zip(parts[1::2],parts[2::2]):
  d=dep.lower()
  if d not in files:continue
  wanted=set(re.findall(r'^\s*[\da-fA-F]+\s+\d+\s+(\S+)\s*$',body,re.M))
  if not wanted:continue
  gap=wanted-exports.get(d,set())
  if gap:missing.append((n,dep,sorted(gap)[:10],len(gap)))
  checks+=len(wanted)
  if n=='tramemath.exe' and d=='qt5pas1.dll':print('Qt5 binding imports:',len(wanted),'missing:',len(gap))
print('Checks:',checks,'Missing:',missing)
if missing:sys.exit(1)
