#!/usr/bin/env python3
"""把 Docs/Design/Components 下的设计图当成「规格源」，量出实际像素值，
再和 SkeuoUI 里的 token 对账。所有尺寸按 @3x（1206 px = 402 pt）换算。"""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
COMP = ROOT / "Docs/Design/Components"
SCALE = 3.0


def px(im, x, y):
    return im.getpixel((x, y))[:3]


def avg(im, box):
    x0, y0, x1, y1 = box
    r = g = b = n = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            p = im.getpixel((x, y))
            r += p[0]
            g += p[1]
            b += p[2]
            n += 1
    return (round(r / n), round(g / n), round(b / n))


def hexc(c):
    return "#%02X%02X%02X" % c


def main():
    out = {}

    # 01 导航栏：竖向渐变，避开中间标题与两侧按钮
    im = Image.open(COMP / "01-navigation-bar.png").convert("RGB")
    h = im.height
    col = [avg(im, (200, y, 240, y + 2)) for y in (4, 20, 40, 66, 90, 115, 128)]
    out["nav"] = {
        "height_px": h, "height_pt": round(h / SCALE, 2),
        "samples_pct": {f"{round(y / h * 100)}%": hexc(c) for y, c in zip((4, 20, 40, 66, 90, 115, 128), col)},
    }

    # 02 标签栏：选中格蓝色（第 3 格中心）、未选中底色
    im = Image.open(COMP / "02-tab-bar.png").convert("RGB")
    h = im.height
    sel = {"top": hexc(avg(im, (560, 30, 660, 40))), "mid": hexc(avg(im, (560, 70, 660, 80))),
           "bottom": hexc(avg(im, (560, 110, 660, 120)))}
    out["tab"] = {"height_px": h, "height_pt": round(h / SCALE, 2), "selected": sel,
                  "unselected_bg": hexc(avg(im, (80, 70, 120, 90)))}

    # 03 列表：逐行扫描分隔线，量行高；取高亮行颜色
    im = Image.open(COMP / "03-list.png").convert("RGB")
    w, h = im.size
    seps = []
    for y in range(1, h):
        c = avg(im, (500, y, 560, y + 1))
        if 150 < sum(c) / 3 < 245:
            if not seps or y - seps[-1] > 3:
                seps.append(y)
    rows = [seps[i + 1] - seps[i] for i in range(len(seps) - 1)]
    out["list"] = {
        "height_px": h, "height_pt": round(h / SCALE, 2),
        "separators_px": seps[:12],
        "row_height_px": rows[:8], "row_height_pt": [round(r / SCALE, 1) for r in rows[:8]],
        "highlight": hexc(avg(im, (500, 520, 560, 540))),
        "background": hexc(avg(im, (500, 60, 560, 70))),
    }

    # 04 控件样张：统计蓝色/灰色按钮主色
    im = Image.open(COMP / "04-controls.png").convert("RGB")
    out["controls"] = {
        "blue_button": hexc(avg(im, (100, 100, 160, 120))),
        "grey_button": hexc(avg(im, (320, 100, 360, 120))),
    }

    # 05 滑块：蓝填充与槽底
    im = Image.open(COMP / "05-slider.png").convert("RGB")
    w, h = im.size
    out["slider"] = {"height_px": h, "pt": round(h / SCALE, 1),
                     "fill": hexc(avg(im, (200, 55, 300, 62))),
                     "track": hexc(avg(im, (800, 55, 900, 62)))}

    # 06 搜索条：金属条与外框白
    im = Image.open(COMP / "06-search-bar.png").convert("RGB")
    out["search"] = {"height_px": im.height, "pt": round(im.height / SCALE, 1),
                     "chrome": hexc(avg(im, (20, 20, 60, 40))),
                     "field": hexc(avg(im, (300, 90, 400, 110)))}

    # 07 迷你条
    im = Image.open(COMP / "07-mini-player.png").convert("RGB")
    out["mini"] = {"height_px": im.height, "pt": round(im.height / SCALE, 1),
                   "bg": hexc(avg(im, (700, 30, 800, 50)))}

    # 08 专辑网格 / 09 封面流 背景
    im = Image.open(COMP / "08-album-grid.png").convert("RGB")
    out["albums"] = {"height_pt": round(im.height / SCALE, 1), "bg": hexc(avg(im, (10, 10, 40, 40)))}
    im = Image.open(COMP / "09-cover-flow.png").convert("RGB")
    out["coverflow"] = {"height_pt": round(im.height / SCALE, 1), "bg": hexc(avg(im, (10, 10, 40, 40)))}

    print(json.dumps(out, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
