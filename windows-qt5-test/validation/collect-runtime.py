from pathlib import Path
import subprocess,re,shutil,sys
base=Path('/tmp/tm-qtwin')
objdump='/tmp/tm-win-tools/root/usr/bin/x86_64-w64-mingw32-objdump'
qt=base/'qt/mingw64'
dest=Path(sys.argv[1]);dest.mkdir(parents=True,exist_ok=True)
allfiles={p.name.lower():p for root in [qt/'bin',*sorted((base/'deps').glob('*/mingw64/bin'))] for p in root.glob('*.dll')}
starts=[qt/'bin'/('Qt5'+n+'.dll') for n in ('Core','Gui','Widgets','Network','PrintSupport')]
pluginroot=qt/'share/qt5/plugins'
plugins=[pluginroot/'platforms/qwindows.dll',pluginroot/'imageformats/qico.dll',pluginroot/'imageformats/qjpeg.dll',pluginroot/'imageformats/qgif.dll']
queue=starts+plugins
if (base/'bind/Qt5Pas1.dll').exists():queue+=[base/'bind/Qt5Pas1.dll']
seen=set(); missing=set(); sysdll=set()
while queue:
 p=queue.pop()
 key=p.name.lower()
 if key in seen: continue
 seen.add(key)
 if p in plugins: target=dest/p.parent.name/p.name
 else: target=dest/p.name
 target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,target)
 out=subprocess.check_output([objdump,'-p',str(p)],text=True,errors='replace')
 for dep in re.findall(r'DLL Name:\s*(\S+)',out):
  name=dep.lower()
  if name in seen: continue
  if name in allfiles: queue.append(allfiles[name])
  elif name.startswith(('lib','qt5')): missing.add(dep)
  else: sysdll.add(dep)
print('Collected',len(seen),'runtime DLLs:',', '.join(sorted(seen)))
print('Missing non-system:',sorted(missing))
print('Windows system:',sorted(sysdll))
if missing: sys.exit(1)
