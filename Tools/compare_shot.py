#!/usr/bin/env python3
"""把 CI 截下来的整屏和设计图裁成并排对照，并给出粗略色差。

输入: shot.png（模拟器截图，1206×2622）、设计图目录
输出: compare-nav.png / compare-tab.png / metrics.json
"""
import json
import sys
from pathlib import Path

from PIL import Image


def row_mean(im, y):
    px = im.crop((0, y, im.width, y + 1)).resize((60, 1))
    data = list(px.getdata())
    return sum(sum(p[:3]) for p in data) / (len(data) * 3)


def find_band(im, start, end, step, threshold=95, min_run=120):
    """从 start 往 end 扫，找第一段连续的暗行（导航栏 / 标签栏）。"""
    run = 0
    band_start = None
    for y in range(start, end, step):
        dark = row_mean(im, y) < threshold
        if dark:
            if band_start is None:
                band_start = y
            run += step
            if run >= min_run:
                return band_start
        else:
            band_start, run = None, 0
    return None


def compose(design_path, shot_crop, out_path, gap=24, bg=(236, 236, 238)):
    design = Image.open(design_path).convert("RGB")
    shot = shot_crop.convert("RGB").resize(design.size, Image.LANCZOS)
    w = design.width * 2 + gap
    h = design.height
    canvas = Image.new("RGB", (w, h), bg)
    canvas.paste(design, (0, 0))
    canvas.paste(shot, (design.width + gap, 0))
    canvas.save(out_path)
    diff = 0
    dp, sp = design.load(), shot.load()
    for y in range(0, h, 4):
        for x in range(0, design.width, 4):
            a, b = dp[x, y], sp[x, y]
            diff += abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])
    n = (h // 4 + 1) * (design.width // 4 + 1) * 3
    return round(diff / n, 1)


def main():
    shot_path, design_dir, out_dir = sys.argv[1:4]
    shot = Image.open(shot_path).convert("RGB")
    design_dir = Path(design_dir)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)

    metrics = {"shot": shot.size}

    # 导航栏固定在「顶部安全区 59pt」下沿，@3x = 177 px；不再靠暗行猜，
    # 否则全屏黑底时会把整个状态栏区当成导航栏。
    nav_top = 59 * 3
    if nav_top is not None:
        nav = shot.crop((0, nav_top, shot.width, nav_top + 132))
        nav.save(out / "shot-nav.png")
        metrics["nav_top_px"] = nav_top
        metrics["nav_mae"] = compose(design_dir / "01-navigation-bar.png", nav, out / "compare-nav.png")
    else:
        metrics["nav_top_px"] = None

    # 标签栏位置是确定的：底部 34pt 安全区 + 49pt 栏体，@3x
    tab_top = shot.height - (34 + 49) * 3
    tab = shot.crop((0, tab_top, shot.width, tab_top + 147))
    tab.save(out / "shot-tab.png")
    metrics["tab_top_px"] = tab_top
    metrics["tab_mae"] = compose(design_dir / "02-tab-bar.png", tab, out / "compare-tab.png")

    (out / "metrics.json").write_text(json.dumps(metrics, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(metrics, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
