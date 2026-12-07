#!/usr/bin/env python3
"""Render the Moon Sweepers design-reference Markdown to PDF.

Dependency: python3 -m pip install --user markdown
Uses a local Chrome/Chromium binary for printing. The Noto Sans SC font is cached
in docs/design-reference/.build and is not committed.
"""
from pathlib import Path
import shutil
import subprocess
import sys
import urllib.request

ROOT = Path(__file__).resolve().parent
MD = ROOT / "moon-sweepers-design-reference.md"
CSS = ROOT / "style.css"
HTML = ROOT / "moon-sweepers-design-reference.html"
PDF = ROOT / "moon-sweepers-design-reference.pdf"
FONT = ROOT / ".build" / "NotoSansSC.ttf"
FONT_URL = "https://raw.githubusercontent.com/google/fonts/main/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf"


def ensure_font():
    if FONT.exists() and FONT.stat().st_size > 1_000_000:
        return
    FONT.parent.mkdir(exist_ok=True)
    print("Downloading Noto Sans SC font…")
    FONT.write_bytes(urllib.request.urlopen(FONT_URL, timeout=30).read())


def chrome_binary():
    for name in ("google-chrome", "chromium", "chromium-browser", "chrome"):
        path = shutil.which(name)
        if path:
            return path
    raise SystemExit("Chrome/Chromium not found; install one or render the HTML manually.")


def main():
    try:
        import markdown
    except ImportError as exc:
        raise SystemExit("Missing dependency: python3 -m pip install --user markdown") from exc
    ensure_font()
    body = markdown.markdown(
        MD.read_text(encoding="utf-8"),
        extensions=["tables", "fenced_code", "md_in_html"],
    )
    html = f"""<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<title>Moon Sweepers 设计参考手册</title>
<style>{CSS.read_text(encoding='utf-8')}</style>
</head>
<body>
{body}
</body>
</html>
"""
    HTML.write_text(html, encoding="utf-8")
    cmd = [
        chrome_binary(),
        "--headless",
        "--disable-gpu",
        "--no-sandbox",
        "--no-pdf-header-footer",
        "--print-to-pdf=" + str(PDF),
        "--virtual-time-budget=10000",
        HTML.as_uri(),
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    print(PDF)


if __name__ == "__main__":
    main()
