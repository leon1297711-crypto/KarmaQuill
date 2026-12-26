"""R21 screenshot initial-review contact sheet.
Composes 12 representative screenshots (latest available per page/system) into one 4x3 sheet
so the whole flow can be reviewed at a glance. Output: docs/screenshots/v4_round-21_regression_sheet.png
Usage: python tools/r21_review_sheet.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SHOTS = ROOT / "docs" / "screenshots"
OUT = SHOTS / "v4_round-21_regression_sheet.png"

ITEMS = [
    ("01 LAUNCH", "v4_round-07_launch.png", "R07"),
    ("02 HOME (1180x700)", "v4_round-19_home_1180.png", "R19"),
    ("03 CAMPAIGN", "v4_round-07_campaign.png", "R07"),
    ("04 ADVENTURE / TOWN", "v4_round-20_atmosphere.png", "R20"),
    ("05 DIALOGUE HUD", "v4_round-09_dialogue.png", "R09"),
    ("06 2d6 CHECK", "v4_round-11_check.png", "R11"),
    ("07 STUDIO + VOICES", "v4_round-13_studio_voices.png", "R13"),
    ("08 RESULT + NEW BADGE", "v4_round-18_badge_unlocked.png", "R18"),
    ("09 ARCHIVE / NOTEBOOK", "v4_round-14_notebook.png", "R14"),
    ("10 CHARACTER", "v4_round-12_character.png", "R12"),
    ("11 STATIONERY SHOP", "v4_round-17_shop.png", "R17"),
    ("12 SETTINGS / PAINTERLY", "v4_round-19_settings.png", "R19"),
]

COLS, ROWS = 4, 3
CELL_W, CELL_H = 480, 287
CAP_H = 34
PAD = 20
GAP = 14
HEAD_H = 58
BG = (18, 25, 23)
PANEL = (29, 42, 38)
GOLD = (214, 165, 101)
BONE = (238, 230, 212)
DIM = (150, 160, 150)


def load_font(size: int, bold: bool = False):
    for name in (("DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"),):
        try:
            return ImageFont.truetype(name, size)
        except Exception:
            pass
    try:
        return ImageFont.load_default(size=size)
    except Exception:
        return ImageFont.load_default()


def main() -> None:
    W = PAD * 2 + COLS * CELL_W + (COLS - 1) * GAP
    H = PAD * 2 + HEAD_H + ROWS * (CELL_H + CAP_H) + (ROWS - 1) * GAP
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    f_head = load_font(26, True)
    f_sub = load_font(14)
    f_cap = load_font(15, True)
    f_src = load_font(13)
    d.text((PAD, PAD + 2), "KARMA & QUILL v4.0 - R21 FULL-FLOW REGRESSION SCREENSHOT REVIEW (12 SHOTS)", font=f_head, fill=BONE)
    d.text((PAD, PAD + 36), "Every page visited in one fresh-save session by tools/r21_fullflow.gd (134 PASS / 0 FAIL). Latest available shot per page; R22 will retake the 12 final shots.", font=f_sub, fill=DIM)
    y0 = PAD + HEAD_H
    for i, (label, fname, rnd) in enumerate(ITEMS):
        r, c = divmod(i, COLS)
        x = PAD + c * (CELL_W + GAP)
        y = y0 + r * (CELL_H + CAP_H + GAP)
        d.rectangle([x - 1, y - 1, x + CELL_W, y + CAP_H + CELL_H], outline=(60, 78, 68))
        d.rectangle([x, y, x + CELL_W - 1, y + CAP_H - 1], fill=PANEL)
        d.text((x + 10, y + 8), label, font=f_cap, fill=GOLD)
        tw = d.textlength(rnd, font=f_src)
        d.text((x + CELL_W - tw - 10, y + 10), rnd, font=f_src, fill=DIM)
        src = Image.open(SHOTS / fname).convert("RGB")
        src.thumbnail((CELL_W, CELL_H), Image.LANCZOS)
        ox = x + (CELL_W - src.width) // 2
        oy = y + CAP_H + (CELL_H - src.height) // 2
        sheet.paste(src, (ox, oy))
    sheet.save(OUT, optimize=True)
    print("saved", OUT, sheet.size, OUT.stat().st_size)


if __name__ == "__main__":
    main()