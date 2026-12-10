#!/usr/bin/env python3
"""把真机截图和 seedream 设计图并排，输出 out/compare-<screen>.png。

设计图是 1206×2622，截图也是 1206×2622；两边都缩到 402 宽再拼，
中间留 12px 缝，左边设计图、右边截图。
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

PAIRS = [
    ("songs", "Docs/Design/iPhone16Pro/01-songs.png"),
    ("nowplaying", "Docs/Design/iPhone16Pro/02-now-playing.png"),
    ("albums", "Docs/Design/iPhone16Pro/04-albums.png"),
]
W = 402
GAP = 12
LABEL = 30


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    out = Path(sys.argv[2] if len(sys.argv) > 2 else "out")
    out.mkdir(parents=True, exist_ok=True)
    for key, design_rel in PAIRS:
        shot_path = out / f"{key}.png"
        design_path = root / design_rel
        if not shot_path.exists() or not design_path.exists():
            print(f"skip {key}")
            continue
        design = Image.open(design_path).convert("RGB")
        shot = Image.open(shot_path).convert("RGB")
        dh = round(design.height * W / design.width)
        sh = round(shot.height * W / shot.width)
        h = max(dh, sh) + LABEL
        canvas = Image.new("RGB", (W * 2 + GAP, h), (22, 22, 24))
        draw = ImageDraw.Draw(canvas)
        draw.text((8, 8), "design", fill=(235, 235, 235))
        draw.text((W + GAP + 8, 8), "screenshot", fill=(235, 235, 235))
        canvas.paste(design.resize((W, dh), Image.LANCZOS), (0, LABEL))
        canvas.paste(shot.resize((W, sh), Image.LANCZOS), (W + GAP, LABEL))
        dest = out / f"compare-{key}.png"
        canvas.save(dest)
        print(f"wrote {dest} ({canvas.width}×{canvas.height})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
