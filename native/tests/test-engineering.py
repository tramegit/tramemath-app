"""Compare the review cases through the Pascal engine and actual GNU Octave."""
from pathlib import Path
import subprocess
import tempfile
import os
native = Path(__file__).resolve().parents[1]
cases = (native / "tests/engineering-cases.txt").read_text().splitlines()
# Pass source as a data file, not shell code.
with tempfile.TemporaryDirectory(prefix="tm-engineering-") as tmp:
    root = Path(tmp)
    inputs = root / "cases.txt"
    inputs.write_text("\n".join(cases)+"\n")
    script = root / "reference.m"
    script.write_text("""fid = fopen(argv(){1}, 'r');
while (ischar(expr = fgetl(fid)))
  res = full(eval(expr));
  printf('%s\n%s\n', expr, mat2str(double(res), 17));
endwhile
fclose(fid);
""".replace("'%s\n%s\n'", "'%s\\n%s\\n'"))
    env = dict(os.environ, OPENBLAS_NUM_THREADS="1")
    references = subprocess.run(["octave-cli","-qf",str(script),str(inputs)],capture_output=True,text=True,check=True,env=env).stdout
    assert len(references.splitlines()) == len(cases)*2, references
    subprocess.run([native/"bin/testengineering"],input=references,text=True,check=True,env=env)
    for i, expr in enumerate(cases):
        worksheet = root / "case.calc"
        worksheet.write_text(">>\nres = "+expr+"\n<<\n")
        subprocess.run([native/"bin/calccli",worksheet,root/"case.typ"],check=True,env=env)
        subprocess.run([native/"bin/typst","compile",root/"case.typ",root/"case.pdf"],check=True,env=env)
    print(f"{len(cases)} worksheets compiled to PDF")
