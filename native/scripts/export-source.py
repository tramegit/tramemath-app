#!/usr/bin/env python3
"""Prepare a reproducible public source archive from an explicit allowlist.

Developer utility only; Python is not a TrameMath runtime dependency.
Local worksheets, saved user styles, caches and bundled executables are excluded.
"""
from pathlib import Path
import argparse
import gzip
import hashlib
import io
import json
import tarfile

ROOT = Path(__file__).resolve().parents[2]
FILES = ["RELEASE-0.9.0.md", "QT5.md", "LICENSE", "THIRD_PARTY_NOTICES.md", "README.md", ".gitignore", "Makefile",
         "native/Makefile", "native/README.md", "native/tramemath.lpr",
         "native/tramemath.lpi", "native/styles/Default.calcstyle",
         "native/tables/revision-table.calc", "native/examples/dados.calc",
         "native/examples/viga.svg", "tm/downloads/SHA256SUMS"]
PATTERNS = ["native/qt5pas/COPYING.TXT", "native/qt5pas/README.TXT", "native/qt5pas/Qt5Pas.pro",
            "native/qt5pas/QX11Info", "native/qt5pas/common.h", "native/qt5pas/src/*.cpp",
            "native/qt5pas/src/*.h", "native/src/*.pas", "native/src/*.inc", "native/tests/*.pas",
            "native/tests/*.lpr", "native/tests/*.lpi", "native/tests/check*.py", "native/tests/test-engineering.py", "native/tests/testlanguages.py", "native/tests/engineering-cases.txt", "native/tests/reductions.m", "native/tests/test-examples.py", "native/tests/testdirectives.py",
            "native/tests/fixtures/*", "native/scripts/*.sh",
            "native/scripts/export-source.py", "native/licenses/*.txt",
            "packaging/*.sh", "packaging/*.desktop", "packaging/*.xml", "packaging/*.spec",
            "native/assets/*.png", "native/assets/*.ico", "native/assets/*.rc",
            "native/assets/*.lua", "native/assets/icon-generation.txt",
            "native/docs/tutorial.typ", "native/docs/lessons.json", "native/docs/project-description.txt", "native/docs/screenshots/*.png",
            "tm/*.html", "tm/*.css", "tm/*.js", "tm/*.txt", "tm/assets/*.png", "tm/assets/gallery/*.png", "native/tests/fixtures/site-showcase/*.calc",
            "native/examples/tutorial/*.calc", "native/examples/tutorial/*.png", "native/examples/tutorial/*.svg", "native/examples/tutorial/*.sm", "native/docs/release-review.txt", "native/docs/revisao-engenharia.md", "native/docs/tutorial-examples/*.calc",
            "native/docs/tutorial-examples/*.png", "native/docs/tutorial-examples/*.svg",
            "native/docs/tutorial-examples/*.sm", "native/examples/27-*.calc",
            "native/examples/28-*.calc", "native/examples/30-*.calc",
            "native/examples/31-*.calc", "native/examples/32-*.calc", "native/examples/34-engineering-verification.calc"]
FILES += ["native/functions/" + name + ".calc"
          for name in ["clamp", "lerp", "simpson", "bissecao", "acr", "acd"]]


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("destination", type=Path)
    args = p.parse_args()
    files = {ROOT / name for name in FILES}
    for pattern in PATTERNS:
        files.update(ROOT.glob(pattern))
    files = sorted(path for path in files if path.is_file() and not path.is_symlink())
    manifest = {str(path.relative_to(ROOT)): hashlib.sha256(path.read_bytes()).hexdigest()
                for path in files}
    args.destination.parent.mkdir(parents=True, exist_ok=True)
    with args.destination.open("wb") as output, gzip.GzipFile(
            filename="", mode="wb", fileobj=output, mtime=0) as compressed, tarfile.open(
            fileobj=compressed, mode="w", format=tarfile.PAX_FORMAT) as archive:
        for path in files:
            name = "tramemath/" + str(path.relative_to(ROOT))
            info = archive.gettarinfo(str(path), arcname=name)
            info.uid = info.gid = info.mtime = 0
            info.uname = info.gname = ""
            with path.open("rb") as source:
                archive.addfile(info, source)
        body = (json.dumps(manifest, indent=2, ensure_ascii=False) + "\n").encode()
        info = tarfile.TarInfo("tramemath/SOURCE_MANIFEST.json")
        info.size = len(body)
        archive.addfile(info, io.BytesIO(body))
    print(f"{len(files)} source/resource files: {args.destination}")


if __name__ == "__main__":
    main()
