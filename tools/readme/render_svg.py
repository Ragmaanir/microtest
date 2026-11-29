"""Render captured ANSI terminal output as a self-contained SVG."""

import argparse
from io import StringIO
from math import ceil
from pathlib import Path
import xml.etree.ElementTree as ET

from rich.console import Console
from rich.terminal_theme import TerminalTheme
from rich.text import Text

# No browser frame or remote fonts; monospace fallback works in README images.
SVG_FORMAT = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}">
<style>
.{unique_id}-matrix {{ font-family: monospace; font-size: {char_height}px; }}
{styles}
</style>
<defs>{lines}</defs>
<rect width="100%" height="100%" fill="black"/>
<g transform="translate(12,12)">
{backgrounds}
<g class="{unique_id}-matrix">{matrix}</g>
</g>
</svg>
"""


def render(source: str) -> str:
    text = Text.from_ansi(source)
    text.expand_tabs(8)
    lines = text.split("\n")
    width = max(1, max(line.cell_len for line in lines))
    console = Console(file=StringIO(), record=True, width=width, color_system="truecolor")
    console.print(text, end="", soft_wrap=True)
    theme = TerminalTheme(
        (0, 0, 0), (255, 255, 255),
        [(0, 0, 0), (128, 0, 0), (0, 128, 0), (128, 128, 0),
         (0, 0, 128), (128, 0, 128), (0, 128, 128), (192, 192, 192)],
        [(128, 128, 128), (255, 0, 0), (0, 255, 0), (255, 255, 0),
         (0, 0, 255), (255, 0, 255), (0, 255, 255), (255, 255, 255)],
    )
    svg = ET.fromstring(console.export_svg(
        title="", theme=theme, code_format=SVG_FORMAT, font_aspect_ratio=0.6,
    ))
    # Rich uses a 20px font and 24.4px line spacing; display it at 13px.
    image_width = max(800, ceil((width * 12 + 24) * 0.65))
    image_height = ceil((len(lines) * 24.4 + 24) * 0.65)
    svg.set("viewBox", f"0 0 {image_width / 0.65:g} {image_height / 0.65:g}")
    svg.set("width", str(image_width))
    svg.set("height", str(image_height))
    ET.register_namespace("", "http://www.w3.org/2000/svg")
    return ET.tostring(svg, encoding="unicode") + "\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.write_text(render(args.input.read_text(encoding="utf-8")), encoding="utf-8")
