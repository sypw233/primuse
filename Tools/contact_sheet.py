#!/usr/bin/env python3
"""把 out/ 下的四张 1206×2622 截图拼成一张 2×2 联络表，方便一眼看完。

用法：python3 Tools/contact_sheet.py out out/sheet.png
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

SCREENS = [("songs", "歌曲"), ("nowplaying", "正在播放"), ("albums", "专辑"), ("gallery", "组件展厅")]
THUMB_W = 402


def main() -> int:
    out_dir = Path(sys.argv[1] if len(sys.argv) > 1 else "out")
    dest = Path(sys.argv[2] if len(sys.argv) > 2 else out_dir / "sheet.png")
    tiles = []
    for key, label in SCREENS:
        path = out_dir / f"{key}.png"
        if not path.exists():
            continue
        im = Image.open(path).convert("RGB")
        h = round(im.height * THUMB_W / im.width)
        tiles.append((label, im.resize((THUMB_W, h), Image.LANCZOS)))
    if not tiles:
        print("no screenshots found")
        return 1
    pad = 16
    label_h = 30
    cols = 2
    rows = (len(tiles) + cols - 1) // cols
    tile_h = max(t[1].height for t in tiles)
    sheet = Image.new("RGB", (cols * THUMB_W + (cols + 1) * pad,
                              rows * (tile_h + label_h) + (rows + 1) * pad), (24, 24, 26))
    draw = ImageDraw.Draw(sheet)
    for i, (label, im) in enumerate(tiles):
        r, c = divmod(i, cols)
        x = pad + c * (THUMB_W + pad)
        y = pad + r * (tile_h + label_h + pad)
        draw.text((x, y + 6), label, fill=(240, 240, 240))
        sheet.paste(im, (x, y + label_h))
    dest.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(dest)
    print(f"wrote {dest} ({sheet.width}×{sheet.height})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
