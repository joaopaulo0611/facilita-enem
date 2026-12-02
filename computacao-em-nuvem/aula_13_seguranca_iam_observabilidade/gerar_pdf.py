#!/usr/bin/env python3
"""Gera o PDF consolidado do Bloco 1 a partir de ENTREGA_BLOCO1.md.

Uso:
    pip install markdown weasyprint   # ou: uv pip install markdown weasyprint
    python3 gerar_pdf.py

As imagens de evidência são lidas de war-room/evidencias/ (caminhos relativos
no Markdown), então rode o script a partir desta pasta.
"""
from pathlib import Path

import markdown
from weasyprint import HTML

BASE = Path(__file__).resolve().parent
SRC = BASE / "ENTREGA_BLOCO1.md"
OUT = BASE / "ENTREGA_BLOCO1_Radar_ENEM.pdf"

CSS = """
@page { size: A4; margin: 2cm 1.8cm; }
body { font-family: "Noto Sans", "DejaVu Sans", Arial, sans-serif; font-size: 10.5pt;
       line-height: 1.45; color: #1a1a1a; }
h1 { font-size: 18pt; color: #0b3d6b; border-bottom: 3px solid #0b3d6b;
     padding-bottom: 6px; margin-top: 0; }
h2 { font-size: 14pt; color: #0b3d6b; border-bottom: 1px solid #c9d6e3;
     padding-bottom: 3px; margin-top: 22px; }
h3 { font-size: 12pt; color: #14538a; margin-top: 16px; }
h4 { font-size: 11pt; color: #14538a; }
a { color: #14538a; text-decoration: none; word-break: break-all; }
code { font-family: "Noto Sans Mono", "DejaVu Sans Mono", monospace; font-size: 9pt;
       background: #f0f3f7; padding: 1px 4px; border-radius: 3px; }
pre { background: #f0f3f7; border: 1px solid #d5deea; border-radius: 5px;
      padding: 10px; font-size: 8.5pt; overflow-wrap: anywhere;
      white-space: pre-wrap; }
pre code { background: none; padding: 0; font-size: 8.5pt; }
table { border-collapse: collapse; width: 100%; margin: 10px 0; font-size: 9pt; }
th, td { border: 1px solid #c9d6e3; padding: 5px 7px; text-align: left;
         vertical-align: top; }
th { background: #0b3d6b; color: #fff; }
tr:nth-child(even) td { background: #f5f8fb; }
img { max-width: 100%; height: auto; border: 1px solid #c9d6e3;
      border-radius: 4px; margin: 6px 0; }
blockquote { border-left: 4px solid #14538a; background: #eef4fa;
             margin: 10px 0; padding: 8px 12px; color: #30465c; }
hr { border: none; border-top: 1px solid #c9d6e3; margin: 18px 0; }
h2 { page-break-after: avoid; }
table, pre, img { page-break-inside: avoid; }
"""


def main() -> None:
    text = SRC.read_text(encoding="utf-8")
    html_body = markdown.markdown(
        text, extensions=["tables", "fenced_code", "toc", "sane_lists"]
    )
    html_doc = (
        f"<!DOCTYPE html><html lang='pt-BR'><head><meta charset='utf-8'>"
        f"<style>{CSS}</style></head><body>{html_body}</body></html>"
    )
    HTML(string=html_doc, base_url=str(BASE)).write_pdf(str(OUT))
    print(f"PDF gerado: {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
