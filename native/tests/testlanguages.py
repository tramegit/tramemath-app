"""Exercise the cover and contents labels in the TRAME 27 languages."""
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile

binary = Path(__file__).resolve().parents[1] / "bin"
languages = {
    "en": "Contents", "pt_BR": "Sumário", "es": "Índice", "fr": "Sommaire",
    "de": "Inhaltsverzeichnis", "it": "Indice", "nl": "Inhoudsopgave",
    "ru": "Оглавление", "pl": "Spis treści", "uk": "Зміст", "cs": "Obsah",
    "sv": "Innehåll", "fi": "Sisällys", "tr": "İçindekiler", "ja": "目次", "zh_CN": "目录",
}
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    for code, title in languages.items():
        source = root / (code + ".calc")
        source.write_text(f"---\nlanguage: {code}\nproject: Demo\nauthor: Paulo\n---\n@cover\n@summary\n# Test\n")
        for ext in ("typ", "docx", "odt"):
            out = source.with_suffix("." + ext)
            subprocess.run([binary / "calccli", source, out], check=True, capture_output=True)
            if ext == "typ":
                pdf = source.with_suffix(".pdf")
                subprocess.run([binary / "typst", "compile", out, pdf], check=True)
                text = subprocess.check_output(["pdftotext", pdf, "-"], text=True)
            else:
                with ZipFile(out) as z:
                    text = z.read("word/document.xml" if ext == "docx" else "content.xml").decode()
            assert title in text and "Paulo" in text, (code, ext, title)
        print(code, "OK",flush=True)
