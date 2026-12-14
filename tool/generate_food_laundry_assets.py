"""Generates original, crisp, high-craft PNG illustrations for HostelMate
Laundry clothing items and Mess/Fooding meals & dishes.

All assets are rendered procedurally using Pillow at 2x supersampled resolution
and downsampled with LANCZOS resampling. Zero web scraping, zero external hotlinks,
zero emojis, zero embedded text, and zero purple/violet/lavender colors.
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
CATALOG_DIR = (
    ROOT / "packages" / "hostelmate_design_system" / "assets" / "catalog"
)
CATALOG_DIR.mkdir(parents=True, exist_ok=True)

# ---------------------------------------------------------------------------
# Color Palette (HostelMate Teal/Mint + Warm Culinary & Fabric Tones; NO purple)
# ---------------------------------------------------------------------------
TEAL = (0, 102, 91)
TEAL_DARK = (0, 77, 68)
TEAL_MID = (15, 118, 110)
MINT_SOFT = (230, 245, 241)
MINT_BORDER = (191, 227, 218)

INK = (23, 27, 32)
SLATE_NAVY = (30, 58, 95)
SLATE_NAVY_DARK = (21, 42, 71)
SLATE_NAVY_LIGHT = (46, 82, 128)

STUDIO_BG = (243, 246, 245)
STUDIO_BG_WARM = (247, 244, 238)
WHITE = (255, 255, 255)
CREAM = (252, 249, 242)
SAND = (238, 220, 190)
SAND_DARK = (212, 186, 148)

TERRACOTTA = (180, 83, 9)
TERRACOTTA_DARK = (146, 64, 14)
AMBER = (245, 158, 11)
AMBER_DEEP = (217, 119, 6)
TURMERIC = (234, 179, 8)
HERB_GREEN = (21, 128, 61)
HERB_BRIGHT = (34, 158, 76)
CHILI_RED = (185, 28, 28)

WOOD_LIGHT = (198, 156, 109)
WOOD_MID = (166, 123, 82)
WOOD_DARK = (128, 90, 56)
STEEL_LIGHT = (232, 236, 240)
STEEL_MID = (196, 203, 212)
STEEL_DARK = (124, 134, 146)
COPPER_MID = (184, 102, 54)
COPPER_DARK = (132, 68, 32)


def _clamp(v: float) -> int:
    return max(0, min(255, int(round(v))))


def lerp_color(
    c1: tuple[int, int, int], c2: tuple[int, int, int], t: float
) -> tuple[int, int, int]:
    return (
        _clamp(c1[0] + (c2[0] - c1[0]) * t),
        _clamp(c1[1] + (c2[1] - c1[1]) * t),
        _clamp(c1[2] + (c2[2] - c1[2]) * t),
    )


def make_radial_bg(
    w: int,
    h: int,
    center_col: tuple[int, int, int],
    edge_col: tuple[int, int, int],
) -> Image.Image:
    """Create a smooth radial studio backdrop."""
    small_w, small_h = max(64, w // 4), max(64, h // 4)
    img = Image.new("RGBA", (small_w, small_h))
    px = img.load()
    cx, cy = small_w * 0.5, small_h * 0.44
    max_d = math.hypot(small_w * 0.65, small_h * 0.65)
    for y in range(small_h):
        for x in range(small_w):
            t = min(1.0, math.hypot(x - cx, y - cy) / max_d)
            t = t * t * (3 - 2 * t)
            px[x, y] = (*lerp_color(center_col, edge_col, t), 255)
    return img.resize((w, h), Image.Resampling.BICUBIC)


def make_wood_table_bg(w: int, h: int, warm_tint: float = 0.0) -> Image.Image:
    """Create a warm oak/teak tabletop background with subtle plank grain."""
    base_top = lerp_color((226, 198, 162), (214, 176, 132), warm_tint)
    base_bot = lerp_color((188, 148, 104), (168, 126, 82), warm_tint)
    img = Image.new("RGBA", (w, h))
    draw = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        col = lerp_color(base_top, base_bot, t)
        draw.line([(0, y), (w, y)], fill=(*col, 255))

    rng = random.Random(101)
    grain = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grain)
    for _ in range(42):
        y = rng.randint(0, h)
        alpha = rng.randint(10, 26)
        dark = rng.choice([True, False])
        col = (95, 62, 34, alpha) if dark else (246, 226, 198, alpha)
        pts = []
        for x in range(0, w + 40, 40):
            dy = math.sin(x * 0.008 + y * 0.05) * 4.5
            pts.append((x, y + dy))
        gd.line(pts, fill=col, width=rng.randint(2, 5))
    grain = grain.filter(ImageFilter.GaussianBlur(1.5))
    img = Image.alpha_composite(img, grain)

    # Subtle vignette for depth
    vig = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vig)
    vd.rectangle([0, 0, w, h], outline=(68, 42, 20, 45), width=28)
    vig = vig.filter(ImageFilter.GaussianBlur(24))
    return Image.alpha_composite(img, vig)


def add_soft_shadow(
    canvas: Image.Image,
    shape_fn,
    offset: tuple[int, int] = (0, 14),
    blur: float = 18.0,
    alpha: int = 58,
) -> Image.Image:
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    shape_fn(sd, (18, 26, 30, alpha), offset)
    shadow = shadow.filter(ImageFilter.GaussianBlur(blur))
    return Image.alpha_composite(canvas, shadow)


def draw_studio_pedestal(canvas: Image.Image, w: int, h: int) -> Image.Image:
    """Soft circular studio halo behind laundry items."""
    halo = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    pad = int(w * 0.11)
    hd.ellipse(
        [pad, pad, w - pad, h - pad],
        fill=(255, 255, 255, 165),
        outline=(*MINT_BORDER, 200),
        width=3,
    )
    return Image.alpha_composite(canvas, halo)


def finish_square(img: Image.Image, out_path: Path, size: int = 384) -> None:
    out = img.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    out.save(out_path, format="PNG", optimize=True)


def finish_landscape(
    img: Image.Image, out_path: Path, w: int = 512, h: int = 384
) -> None:
    out = img.resize((w, h), Image.Resampling.LANCZOS).convert("RGBA")
    out.save(out_path, format="PNG", optimize=True)


# ===========================================================================
# PART 1: LAUNDRY CLOTHING ITEMS (768x768 -> 384x384)
# ===========================================================================
S = 768


def gen_shirt() -> Image.Image:
    canvas = make_radial_bg(S, S, (249, 251, 251), (229, 239, 236))
    canvas = draw_studio_pedestal(canvas, S, S)

    body_poly = [
        (276, 174),  # left collar base
        (384, 198),  # center neck
        (492, 174),  # right collar base
        (606, 224),  # right shoulder
        (676, 344),  # right sleeve outer
        (596, 392),  # right sleeve cuff
        (548, 316),  # right armpit
        (536, 594),  # right hem
        (232, 594),  # left hem
        (220, 316),  # left armpit
        (172, 392),  # left sleeve cuff
        (92, 344),   # left sleeve outer
        (162, 224),  # left shoulder
    ]

    def draw_shadow(d: ImageDraw.ImageDraw, col, off):
        d.polygon([(x + off[0], y + off[1]) for x, y in body_poly], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 16), 18, 52)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Crisp sky-tinted white oxford shirt
    shirt_fill = (242, 248, 252)
    shirt_shade = (212, 226, 236)
    shirt_outline = (71, 85, 105)
    d.polygon(body_poly, fill=shirt_fill, outline=shirt_outline, width=5)

    # Subtle side shading
    d.polygon(
        [(548, 316), (536, 594), (484, 594), (498, 290)],
        fill=(226, 237, 245, 190),
    )
    # Sleeve fold shadows
    d.line([(220, 316), (170, 228)], fill=shirt_shade, width=6)
    d.line([(548, 316), (598, 228)], fill=shirt_shade, width=6)

    # Center placket
    d.rectangle([370, 200, 398, 592], fill=(230, 240, 247), outline=shirt_outline, width=3)

    # Collar leaves
    d.polygon(
        [(282, 168), (384, 212), (344, 266), (264, 208)],
        fill=WHITE,
        outline=shirt_outline,
        width=4,
    )
    d.polygon(
        [(486, 168), (384, 212), (424, 266), (504, 208)],
        fill=WHITE,
        outline=shirt_outline,
        width=4,
    )
    # Inner collar stand
    d.polygon(
        [(292, 166), (384, 150), (476, 166), (384, 204)],
        fill=(196, 214, 228),
        outline=shirt_outline,
        width=4,
    )

    # Chest pocket with subtle teal trim
    d.rounded_rectangle(
        [430, 296, 504, 376], radius=10, fill=(234, 243, 249), outline=shirt_outline, width=3
    )
    d.line([(432, 312), (502, 312)], fill=TEAL, width=5)

    # Buttons
    for by in (238, 306, 374, 442, 510):
        d.ellipse([377, by - 7, 391, by + 7], fill=(250, 252, 255), outline=shirt_outline, width=2)
        d.ellipse([382, by - 2, 386, by + 2], fill=shirt_outline)

    # Hem curve stitch
    d.line([(238, 578), (530, 578)], fill=(148, 163, 184), width=3)
    return Image.alpha_composite(canvas, layer)


def gen_tshirt() -> Image.Image:
    canvas = make_radial_bg(S, S, (249, 251, 251), (229, 239, 236))
    canvas = draw_studio_pedestal(canvas, S, S)

    poly = [
        (306, 174),
        (384, 202),
        (462, 174),
        (586, 218),
        (666, 336),
        (580, 386),
        (536, 326),
        (528, 592),
        (240, 592),
        (232, 326),
        (188, 386),
        (102, 336),
        (182, 218),
    ]

    def draw_shadow(d, col, off):
        d.polygon([(x + off[0], y + off[1]) for x, y in poly], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 16), 18, 56)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    d.polygon(poly, fill=TEAL, outline=TEAL_DARK, width=5)
    # Soft highlight on left chest & shoulder
    d.polygon(
        [(252, 224), (350, 224), (324, 586), (246, 586)],
        fill=(14, 124, 112, 120),
    )
    # Crew-neck ribbing
    d.arc([302, 134, 466, 232], start=10, end=170, fill=TEAL_DARK, width=18)
    d.arc([308, 138, 460, 226], start=12, end=168, fill=(20, 138, 125), width=9)
    # Inner neck back
    d.chord([308, 152, 460, 214], start=180, end=360, fill=(0, 62, 54), outline=TEAL_DARK, width=3)

    # Sleeve & bottom twin-needle stitch lines
    d.line([(186, 376), (110, 329)], fill=MINT_SOFT, width=3)
    d.line([(582, 376), (658, 329)], fill=MINT_SOFT, width=3)
    d.line([(244, 574), (524, 574)], fill=(191, 227, 218, 190), width=3)

    # Clean geometric HostelMate stripe accent on chest
    d.rounded_rectangle([280, 310, 488, 326], radius=6, fill=(230, 245, 241, 220))
    d.rounded_rectangle([280, 340, 420, 352], radius=5, fill=(191, 227, 218, 190))
    return Image.alpha_composite(canvas, layer)


def gen_trousers() -> Image.Image:
    canvas = make_radial_bg(S, S, (249, 251, 251), (229, 239, 236))
    canvas = draw_studio_pedestal(canvas, S, S)

    poly = [
        (246, 156),  # top left
        (522, 156),  # top right
        (548, 324),  # right hip
        (566, 614),  # right outer hem
        (434, 614),  # right inner hem
        (384, 356),  # crotch
        (334, 614),  # left inner hem
        (202, 614),  # left outer hem
        (220, 324),  # left hip
    ]

    def draw_shadow(d, col, off):
        d.polygon([(x + off[0], y + off[1]) for x, y in poly], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 16), 18, 56)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    d.polygon(poly, fill=SLATE_NAVY, outline=(18, 34, 58), width=5)

    # Leg crease highlights
    d.line([(292, 234), (268, 608)], fill=SLATE_NAVY_LIGHT, width=5)
    d.line([(476, 234), (500, 608)], fill=SLATE_NAVY_LIGHT, width=5)

    # Waistband
    d.rectangle([244, 156, 524, 198], fill=SLATE_NAVY_DARK, outline=(18, 34, 58), width=4)
    # Belt loops
    for bx in (266, 336, 426, 496):
        d.rectangle([bx, 154, bx + 12, 202], fill=(42, 74, 114), outline=(18, 34, 58), width=2)

    # Center button + fly J-stitch
    d.ellipse([374, 167, 394, 187], fill=(214, 186, 148), outline=(120, 90, 50), width=2)
    d.line([(384, 198), (384, 294)], fill=(18, 34, 58), width=4)
    d.arc([356, 240, 384, 304], start=0, end=90, fill=(214, 186, 148), width=3)

    # Side slant pockets
    d.line([(244, 208), (222, 292)], fill=(214, 186, 148), width=3)
    d.line([(524, 208), (546, 292)], fill=(214, 186, 148), width=3)

    # Cuffed hems
    d.rectangle([200, 590, 336, 616], fill=SLATE_NAVY_DARK, outline=(18, 34, 58), width=3)
    d.rectangle([432, 590, 568, 616], fill=SLATE_NAVY_DARK, outline=(18, 34, 58), width=3)
    return Image.alpha_composite(canvas, layer)


def gen_kurta() -> Image.Image:
    canvas = make_radial_bg(S, S, (251, 249, 244), (239, 232, 218))
    canvas = draw_studio_pedestal(canvas, S, S)

    poly = [
        (320, 152),
        (384, 172),
        (448, 152),
        (556, 198),
        (652, 466),
        (586, 492),
        (520, 314),
        (526, 618),
        (242, 618),
        (248, 314),
        (182, 492),
        (116, 466),
        (212, 198),
    ]

    def draw_shadow(d, col, off):
        d.polygon([(x + off[0], y + off[1]) for x, y in poly], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 16), 18, 52)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    d.polygon(poly, fill=(246, 235, 214), outline=TERRACOTTA_DARK, width=5)

    # Side shadow fold
    d.polygon([(520, 314), (526, 616), (484, 616), (486, 286)], fill=(232, 214, 184))

    # Mandarin collar
    d.polygon(
        [(316, 142), (384, 168), (452, 142), (446, 180), (384, 204), (322, 180)],
        fill=TERRACOTTA,
        outline=TERRACOTTA_DARK,
        width=4,
    )
    # Embroidered front placket
    d.rounded_rectangle(
        [368, 198, 400, 366], radius=6, fill=TERRACOTTA, outline=TERRACOTTA_DARK, width=3
    )
    for by in (228, 272, 316):
        d.ellipse([378, by - 6, 390, by + 6], fill=SAND, outline=TERRACOTTA_DARK, width=2)

    # Subtle geometric cuff & hem border
    d.line([(244, 594), (524, 594)], fill=TERRACOTTA, width=8)
    d.line([(244, 580), (524, 580)], fill=AMBER_DEEP, width=3)
    d.line([(122, 456), (186, 480)], fill=TERRACOTTA, width=7)
    d.line([(646, 456), (582, 480)], fill=TERRACOTTA, width=7)
    return Image.alpha_composite(canvas, layer)


def gen_bedsheet() -> Image.Image:
    canvas = make_radial_bg(S, S, (249, 251, 251), (229, 239, 236))
    canvas = draw_studio_pedestal(canvas, S, S)

    def draw_shadow(d, col, off):
        d.rounded_rectangle(
            [156 + off[0], 246 + off[1], 612 + off[0], 568 + off[1]],
            radius=32,
            fill=col,
        )

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 18), 20, 56)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Bottom folded layer
    d.rounded_rectangle(
        [156, 338, 612, 560], radius=28, fill=(214, 234, 228), outline=TEAL_DARK, width=5
    )
    # Middle folded layer
    d.rounded_rectangle(
        [172, 276, 596, 482], radius=28, fill=WHITE, outline=TEAL_DARK, width=5
    )
    # Top main folded sheet with crisp teal stripes
    d.rounded_rectangle(
        [188, 214, 580, 412], radius=28, fill=MINT_SOFT, outline=TEAL_DARK, width=5
    )
    for sx in range(230, 560, 48):
        d.line([(sx, 220), (sx, 406)], fill=MINT_BORDER, width=14)
    for sy in range(254, 400, 48):
        d.line([(194, sy), (574, sy)], fill=(208, 236, 228, 160), width=10)

    # Folded corner flap
    d.polygon(
        [(460, 214), (580, 214), (580, 326)],
        fill=STUDIO_BG,
    )
    d.polygon(
        [(460, 214), (460, 326), (580, 326)],
        fill=WHITE,
        outline=TEAL_DARK,
        width=5,
    )

    # Clean cotton ribbon strap holding the folded bedsheet set
    d.rounded_rectangle(
        [332, 206, 436, 568], radius=14, fill=TEAL, outline=TEAL_DARK, width=4
    )
    d.line([(348, 212), (348, 562)], fill=(20, 140, 128), width=4)
    return Image.alpha_composite(canvas, layer)


def gen_towel() -> Image.Image:
    canvas = make_radial_bg(S, S, (251, 249, 244), (239, 232, 218))
    canvas = draw_studio_pedestal(canvas, S, S)

    def draw_shadow(d, col, off):
        d.rounded_rectangle(
            [154 + off[0], 224 + off[1], 614 + off[0], 568 + off[1]],
            radius=36,
            fill=col,
        )

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 18), 20, 54)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Bottom plush amber-terracotta towel
    d.rounded_rectangle(
        [154, 420, 614, 562], radius=48, fill=(217, 119, 6), outline=(146, 64, 14), width=5
    )
    d.rounded_rectangle(
        [176, 444, 592, 470], radius=10, fill=(245, 158, 11)
    )
    # Right rolled edge highlight
    d.ellipse([540, 426, 608, 556], fill=(194, 98, 12), outline=(146, 64, 14), width=4)

    # Middle cream bath towel
    d.rounded_rectangle(
        [170, 306, 598, 438], radius=44, fill=(250, 245, 234), outline=(148, 126, 98), width=5
    )
    d.line([(204, 396), (558, 396)], fill=(212, 186, 148), width=12)
    d.ellipse([528, 312, 592, 432], fill=(236, 224, 202), outline=(148, 126, 98), width=4)

    # Top teal HostelMate towel
    d.rounded_rectangle(
        [188, 198, 580, 324], radius=40, fill=TEAL, outline=TEAL_DARK, width=5
    )
    d.line([(220, 282), (534, 282)], fill=MINT_BORDER, width=10)
    d.line([(220, 264), (534, 264)], fill=(20, 140, 128), width=5)
    d.ellipse([514, 204, 574, 318], fill=TEAL_MID, outline=TEAL_DARK, width=4)
    d.arc([530, 228, 560, 294], start=280, end=80, fill=MINT_SOFT, width=4)
    return Image.alpha_composite(canvas, layer)


def gen_jacket() -> Image.Image:
    canvas = make_radial_bg(S, S, (249, 251, 251), (229, 239, 236))
    canvas = draw_studio_pedestal(canvas, S, S)

    poly = [
        (300, 158),
        (384, 174),
        (468, 158),
        (590, 212),
        (658, 466),
        (582, 492),
        (536, 326),
        (530, 602),
        (238, 602),
        (232, 326),
        (186, 492),
        (110, 466),
        (178, 212),
    ]

    def draw_shadow(d, col, off):
        d.polygon([(x + off[0], y + off[1]) for x, y in poly], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 16), 18, 56)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    jacket_main = (45, 74, 67)
    jacket_dark = (28, 48, 43)
    jacket_light = (66, 102, 93)

    d.polygon(poly, fill=jacket_main, outline=jacket_dark, width=5)

    # Puffer horizontal baffle seams
    for sy in (284, 366, 448, 528):
        d.line([(238, sy), (530, sy)], fill=jacket_dark, width=4)
        d.line([(238, sy + 5), (530, sy + 5)], fill=jacket_light, width=3)

    # Stand collar
    d.rounded_rectangle(
        [296, 142, 472, 206], radius=16, fill=jacket_dark, outline=(18, 32, 29), width=4
    )
    # Center metallic zipper
    d.rectangle([376, 190, 392, 600], fill=(203, 213, 225), outline=jacket_dark, width=3)
    for zy in range(204, 594, 14):
        d.line([(379, zy), (389, zy)], fill=(100, 116, 139), width=3)
    # Zipper pull
    d.rounded_rectangle([374, 212, 394, 240], radius=5, fill=AMBER, outline=TERRACOTTA_DARK, width=2)

    # Side angled pockets
    d.line([(264, 410), (318, 496)], fill=(203, 213, 225), width=6)
    d.line([(504, 410), (450, 496)], fill=(203, 213, 225), width=6)

    # Ribbed cuffs & bottom hem
    d.rectangle([238, 574, 530, 604], fill=jacket_dark, outline=(18, 32, 29), width=4)
    d.polygon([(112, 444), (190, 472), (182, 494), (108, 466)], fill=jacket_dark)
    d.polygon([(656, 444), (578, 472), (586, 494), (660, 466)], fill=jacket_dark)
    return Image.alpha_composite(canvas, layer)


def gen_delicates() -> Image.Image:
    canvas = make_radial_bg(S, S, (250, 251, 250), (226, 240, 236))
    canvas = draw_studio_pedestal(canvas, S, S)

    # Fine-knit seafoam-ivory cardigan / silk shawl on wooden hanger + care droplets
    def draw_shadow(d, col, off):
        d.rounded_rectangle(
            [184 + off[0], 254 + off[1], 584 + off[0], 586 + off[1]],
            radius=36,
            fill=col,
        )

    canvas = add_soft_shadow(canvas, draw_shadow, (0, 16), 20, 46)
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Wooden hanger hook + bar
    d.arc([356, 122, 412, 178], start=150, end=25, fill=(100, 116, 139), width=8)
    d.line([(384, 176), (384, 210)], fill=(100, 116, 139), width=8)
    d.polygon(
        [(384, 204), (586, 286), (576, 308), (384, 232), (192, 308), (182, 286)],
        fill=WOOD_MID,
        outline=WOOD_DARK,
        width=4,
    )

    # Delicate draped silk blouse/cardigan with soft flutter sleeves
    garment_poly = [
        (308, 246),
        (384, 308),
        (460, 246),
        (566, 286),
        (604, 412),
        (542, 424),
        (534, 578),
        (234, 578),
        (226, 424),
        (164, 412),
        (202, 286),
    ]
    d.polygon(garment_poly, fill=(246, 251, 249), outline=TEAL_MID, width=5)

    # Soft seafoam rib texture lines
    for gx in range(258, 520, 28):
        d.line([(gx, 330), (gx, 566)], fill=(208, 235, 228), width=4)

    # Scalloped delicate neckline lace trim following the V-neck
    for t_step in range(7):
        t = t_step / 6.0
        lx = int(312 + t * 144)
        ly = int(260 + (1.0 - abs(t - 0.5) * 2.0) * 44)
        d.ellipse([lx - 10, ly - 10, lx + 10, ly + 10], fill=MINT_SOFT, outline=TEAL_MID, width=3)

    # Gentle water care droplets (zero purple, crisp sky-blue + teal)
    for dx, dy, r in [(162, 464, 26), (602, 434, 22)]:
        drop = [(dx, dy - int(r * 1.4)), (dx + r, dy + int(r * 0.3)), (dx - r, dy + int(r * 0.3))]
        d.polygon(drop, fill=(186, 230, 253), outline=(2, 132, 199), width=4)
        d.ellipse(
            [dx - r, dy - int(r * 0.3), dx + r, dy + int(r * 1.2)],
            fill=(186, 230, 253),
            outline=(2, 132, 199),
            width=4,
        )
        d.polygon(
            [(dx, dy - int(r * 1.2)), (dx + int(r * 0.8), dy + int(r * 0.3)), (dx - int(r * 0.8), dy + int(r * 0.3))],
            fill=(186, 230, 253),
        )
        d.ellipse([dx - int(r * 0.45), dy + 2, dx - int(r * 0.1), dy + int(r * 0.45)], fill=WHITE)

    return Image.alpha_composite(canvas, layer)


# ===========================================================================
# PART 2: MESS / FOODING MEALS & DISHES (1024x768 -> 512x384)
# ===========================================================================
FW, FH = 1024, 768


def draw_steel_bowl(
    d: ImageDraw.ImageDraw, cx: int, cy: int, rx: int, ry: int, inner_col: tuple[int, int, int]
) -> None:
    # Outer metallic rim
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=STEEL_LIGHT, outline=STEEL_DARK, width=6)
    d.ellipse(
        [cx - rx + 12, cy - ry + 10, cx + rx - 12, cy + ry - 10],
        fill=STEEL_MID,
        outline=STEEL_DARK,
        width=3,
    )
    d.ellipse(
        [cx - rx + 22, cy - ry + 18, cx + rx - 22, cy + ry - 18],
        fill=inner_col,
        outline=(90, 96, 104),
        width=3,
    )


def draw_coriander_sprig(d: ImageDraw.ImageDraw, x: int, y: int, scale: float = 1.0) -> None:
    r = int(12 * scale)
    for dx, dy in [(-r, -4), (r, -2), (0, -r), (-int(r * 0.6), r // 2), (int(r * 0.6), r // 2)]:
        d.ellipse([x + dx - r // 2, y + dy - r // 2, x + dx + r // 2, y + dy + r // 2], fill=HERB_GREEN)
    d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=HERB_BRIGHT)


def draw_steam_wisps(canvas: Image.Image, points: list[tuple[int, int]]) -> Image.Image:
    steam = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(steam)
    for sx, sy in points:
        pts = []
        for i in range(18):
            t = i / 17.0
            pts.append((sx + math.sin(t * 5.0) * 14, sy - t * 88))
        sd.line(pts, fill=(255, 255, 255, 110), width=10)
    steam = steam.filter(ImageFilter.GaussianBlur(7))
    return Image.alpha_composite(canvas, steam)


def gen_breakfast_poha() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.25)

    def draw_shadow(d, col, off):
        d.ellipse([210 + off[0], 110 + off[1], 790 + off[0], 660 + off[1]], fill=col)
        d.ellipse([730 + off[0], 450 + off[1], 900 + off[0], 610 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (10, 22), 24, 95)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Dark ceramic/stoneware bowl with rim highlight
    cx, cy, rx, ry = 496, 386, 286, 266
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(42, 48, 54), outline=(22, 26, 30), width=6)
    d.ellipse([cx - rx + 18, cy - ry + 16, cx + rx - 18, cy + ry - 16], fill=(64, 72, 80))
    d.ellipse([cx - rx + 30, cy - ry + 26, cx + rx - 30, cy + ry - 26], fill=(242, 186, 28))

    rng = random.Random(42)
    # Fluffy turmeric poha flakes
    for _ in range(520):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 1)) * (rx - 52)
        px = cx + math.cos(ang) * rad
        py = cy + math.sin(ang) * rad * 0.90
        col = rng.choice(
            [(250, 204, 21), (245, 158, 11), (253, 224, 71), (234, 179, 8)]
        )
        rw, rh = rng.randint(10, 18), rng.randint(6, 11)
        d.ellipse([px - rw, py - rh, px + rw, py + rh], fill=col)

    # Roasted peanuts
    for _ in range(28):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0.05, 0.85)) * (rx - 64)
        px = cx + math.cos(ang) * rad
        py = cy + math.sin(ang) * rad * 0.88
        d.ellipse([px - 12, py - 8, px + 12, py + 8], fill=(161, 98, 38), outline=(113, 63, 18), width=2)
        d.ellipse([px - 6, py - 4, px + 2, py], fill=(202, 138, 72))

    # Mustard seeds & diced red onion bits
    for _ in range(42):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 0.88)) * (rx - 64)
        px = cx + math.cos(ang) * rad
        py = cy + math.sin(ang) * rad * 0.88
        d.ellipse([px - 3, py - 3, px + 3, py + 3], fill=(30, 26, 22))
    for _ in range(18):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 0.82)) * (rx - 70)
        px = cx + math.cos(ang) * rad
        py = cy + math.sin(ang) * rad * 0.88
        d.rectangle([px - 6, py - 5, px + 6, py + 5], fill=(248, 250, 252), outline=(220, 190, 195), width=1)

    # Curry leaves & fresh coriander center garnish
    for lx, ly in [(378, 330), (594, 344), (446, 466), (552, 454)]:
        d.ellipse([lx - 18, ly - 8, lx + 18, ly + 8], fill=HERB_GREEN, outline=(14, 90, 40), width=2)
    draw_coriander_sprig(d, 496, 376, scale=1.6)
    draw_coriander_sprig(d, 524, 356, scale=1.2)

    # Golden sev garnish ring
    for _ in range(46):
        ang = rng.uniform(0, math.tau)
        rad = rng.uniform(30, 145)
        px = cx + math.cos(ang) * rad
        py = cy + math.sin(ang) * rad * 0.85
        d.line([(px - 10, py - 3), (px + 10, py + 4)], fill=(254, 240, 138), width=4)

    # Fresh lemon wedge on the wooden table beside bowl
    d.pieslice([740, 444, 892, 596], start=20, end=200, fill=(250, 204, 21), outline=(202, 138, 4), width=5)
    d.pieslice([752, 456, 880, 584], start=24, end=196, fill=(254, 249, 195))
    d.pieslice([760, 464, 872, 576], start=28, end=192, fill=(253, 224, 71))

    res = Image.alpha_composite(canvas, layer)
    return draw_steam_wisps(res, [(450, 260), (510, 240), (560, 265)])


def gen_lunch_thali() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.4)

    def draw_shadow(d, col, off):
        d.ellipse([160 + off[0], 66 + off[1], 864 + off[0], 710 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (12, 22), 26, 98)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Brushed stainless steel round thali
    cx, cy, rx, ry = 512, 384, 344, 314
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=STEEL_LIGHT, outline=STEEL_DARK, width=6)
    d.ellipse([cx - rx + 18, cy - ry + 16, cx + rx - 18, cy + ry - 16], fill=(214, 220, 228), outline=STEEL_MID, width=4)
    d.ellipse([cx - rx + 32, cy - ry + 28, cx + rx - 32, cy + ry - 28], fill=(224, 230, 236))

    # Katori 1 (top-left): Golden Dal Tadka
    draw_steel_bowl(d, 370, 226, 98, 88, AMBER_DEEP)
    d.ellipse([326, 198, 412, 252], fill=AMBER)
    d.arc([332, 200, 404, 250], start=20, end=200, fill=CHILI_RED, width=5)
    draw_coriander_sprig(d, 370, 224, scale=0.9)

    # Katori 2 (top-center-right): Spiced Paneer / Rajma Curry
    draw_steel_bowl(d, 560, 212, 96, 86, (180, 72, 20))
    for px, py in [(530, 198), (566, 192), (586, 222), (542, 228)]:
        d.rounded_rectangle([px - 13, py - 10, px + 13, py + 10], radius=5, fill=(252, 244, 224), outline=(217, 119, 6), width=2)
    draw_coriander_sprig(d, 562, 208, scale=0.8)

    # Katori 3 (right): Fresh Curd / Raita
    draw_steel_bowl(d, 694, 336, 86, 78, (250, 250, 248))
    d.ellipse([656, 304, 732, 368], fill=WHITE)
    for rxp, ryp in [(680, 326), (706, 334), (692, 348), (674, 342)]:
        d.ellipse([rxp - 2, ryp - 2, rxp + 2, ryp + 2], fill=(120, 80, 40))
    draw_coriander_sprig(d, 694, 332, scale=0.75)

    # Mound of Steamed Jeera Rice (center-right bottom)
    d.ellipse([484, 360, 718, 574], fill=(248, 249, 250), outline=(218, 224, 230), width=4)
    rng = random.Random(7)
    for _ in range(180):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 1)) * 96
        gx = 600 + math.cos(ang) * rad
        gy = 466 + math.sin(ang) * rad * 0.85
        d.ellipse([gx - 6, gy - 3, gx + 6, gy + 3], fill=WHITE, outline=(228, 232, 236), width=1)
    for _ in range(16):
        ang = rng.uniform(0, math.tau)
        rad = rng.uniform(10, 80)
        gx = 600 + math.cos(ang) * rad
        gy = 466 + math.sin(ang) * rad * 0.85
        d.line([(gx - 4, gy - 2), (gx + 4, gy + 2)], fill=(120, 80, 40), width=3)

    # Two warm Phulka Rotis (bottom-left)
    for ox, oy in [(340, 488), (382, 464)]:
        d.ellipse([ox - 116, oy - 98, ox + 116, oy + 98], fill=(214, 158, 92), outline=(168, 114, 56), width=4)
        d.ellipse([ox - 102, oy - 84, ox + 102, oy + 84], fill=(228, 178, 114))
        for bx, by in [(-36, -24), (28, -32), (10, 28), (-42, 22), (48, 8)]:
            d.ellipse([ox + bx - 12, oy + by - 9, ox + bx + 12, oy + by + 9], fill=(148, 92, 42, 165))

    # Fresh Cucumber & Tomato salad slices (left edge)
    for cxp, cyp in [(262, 344), (298, 366)]:
        d.ellipse([cxp - 28, cyp - 24, cxp + 28, cyp + 24], fill=HERB_GREEN, outline=(14, 90, 40), width=3)
        d.ellipse([cxp - 20, cyp - 16, cxp + 20, cyp + 16], fill=(187, 247, 208))
    d.ellipse([246, 378, 294, 418], fill=CHILI_RED, outline=(127, 29, 29), width=3)

    return Image.alpha_composite(canvas, layer)


def gen_dinner_dal_roti() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.65)

    def draw_shadow(d, col, off):
        d.ellipse([128 + off[0], 144 + off[1], 656 + off[0], 636 + off[1]], fill=col)
        d.ellipse([610 + off[0], 116 + off[1], 926 + off[0], 414 + off[1]], fill=col)
        d.ellipse([540 + off[0], 404 + off[1], 920 + off[0], 696 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (12, 24), 26, 105)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Copper-rimmed Dal Makhani handi bowl (left hero)
    cx, cy, rx, ry = 390, 386, 256, 236
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=COPPER_MID, outline=COPPER_DARK, width=6)
    d.ellipse([cx - rx + 20, cy - ry + 18, cx + rx - 20, cy + ry - 18], fill=STEEL_LIGHT, outline=STEEL_DARK, width=3)
    d.ellipse([cx - rx + 32, cy - ry + 28, cx + rx - 32, cy + ry - 28], fill=(116, 48, 18))
    d.ellipse([cx - rx + 52, cy - ry + 48, cx + rx - 52, cy + ry - 48], fill=(142, 62, 24))

    # Rich cream swirl + butter pat
    d.arc([260, 268, 520, 502], start=20, end=270, fill=(254, 249, 235), width=16)
    d.arc([310, 312, 472, 460], start=60, end=320, fill=(254, 243, 199), width=11)
    d.rounded_rectangle([366, 360, 420, 412], radius=8, fill=(253, 224, 71), outline=(217, 119, 6), width=3)
    draw_coriander_sprig(d, 392, 344, scale=1.35)

    # Top-right Steamed Rice bowl
    draw_steel_bowl(d, 766, 260, 152, 138, (246, 248, 250))
    rng = random.Random(19)
    for _ in range(160):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 1)) * 108
        gx = 766 + math.cos(ang) * rad
        gy = 260 + math.sin(ang) * rad * 0.85
        d.ellipse([gx - 7, gy - 3, gx + 7, gy + 3], fill=WHITE, outline=(224, 230, 236), width=1)
    draw_coriander_sprig(d, 766, 254, scale=1.0)

    # Bottom-right folded Tandoori Rotis on plate
    d.ellipse([546, 412, 916, 686], fill=(248, 250, 252), outline=STEEL_MID, width=5)
    for ox, oy in [(708, 558), (754, 536)]:
        d.ellipse([ox - 120, oy - 96, ox + 120, oy + 96], fill=(214, 156, 90), outline=(156, 102, 46), width=4)
        d.ellipse([ox - 104, oy - 80, ox + 104, oy + 80], fill=(228, 178, 114))
        for bx, by in [(-38, -24), (24, -30), (14, 26), (-44, 18), (52, 6)]:
            d.ellipse([ox + bx - 12, oy + by - 8, ox + bx + 12, oy + by + 8], fill=(120, 72, 30, 175))

    res = Image.alpha_composite(canvas, layer)
    return draw_steam_wisps(res, [(340, 220), (410, 200), (766, 150)])


def gen_snacks_chai() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.35)

    def draw_shadow(d, col, off):
        d.ellipse([130 + off[0], 394 + off[1], 470 + off[0], 666 + off[1]], fill=col)
        d.ellipse([440 + off[0], 290 + off[1], 910 + off[0], 666 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (12, 22), 24, 96)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Ceramic saucer for cutting chai glass (left)
    d.ellipse([134, 414, 464, 654], fill=(244, 246, 248), outline=STEEL_MID, width=5)
    d.ellipse([196, 464, 402, 608], fill=(226, 232, 240))

    # Ribbed glass tumbler of masala chai
    glass_poly = [(206, 212), (392, 212), (366, 540), (232, 540)]
    d.polygon(glass_poly, fill=(228, 242, 244, 220), outline=(148, 163, 184), width=5)
    # Warm caramel masala chai fill
    chai_poly = [(216, 256), (382, 256), (360, 524), (238, 524)]
    d.polygon(chai_poly, fill=(180, 102, 42))
    # Glass vertical ribs
    for rx in (244, 280, 318, 354):
        d.line([(rx, 218), (int(299 + (rx - 299) * 0.78), 532)], fill=(255, 255, 255, 110), width=6)
    # Frothy tea surface + rim
    d.ellipse([214, 238, 384, 278], fill=(214, 146, 82), outline=(238, 198, 144), width=4)
    d.ellipse([206, 194, 392, 232], fill=(255, 255, 255, 90), outline=(148, 163, 184), width=5)

    # Plate with 2 golden crispy samosas + mint chutney (right)
    d.ellipse([446, 294, 908, 654], fill=(250, 251, 252), outline=STEEL_MID, width=6)
    d.ellipse([484, 326, 870, 622], fill=(241, 245, 249))

    # Mint-coriander chutney katori
    draw_steel_bowl(d, 774, 412, 74, 64, HERB_GREEN)
    d.ellipse([724, 372, 824, 452], fill=HERB_BRIGHT)

    # Two golden triangular samosas
    for pts in [
        [(520, 488), (626, 314), (710, 484)],
        [(606, 566), (724, 428), (820, 566)],
    ]:
        d.polygon(pts, fill=(217, 134, 34), outline=(146, 76, 14), width=5)
        # Crispy crust texture spots
        cx_s = sum(p[0] for p in pts) // 3
        cy_s = sum(p[1] for p in pts) // 3
        d.ellipse([cx_s - 22, cy_s - 12, cx_s + 24, cy_s + 16], fill=(234, 158, 54))
        d.line([pts[0], pts[2]], fill=(168, 92, 22), width=9)

    res = Image.alpha_composite(canvas, layer)
    return draw_steam_wisps(res, [(274, 174), (324, 162)])


def gen_dish_dal() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.45)

    def draw_shadow(d, col, off):
        d.ellipse([204 + off[0], 102 + off[1], 820 + off[0], 666 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (10, 22), 24, 98)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    draw_steel_bowl(d, 512, 384, 294, 268, AMBER_DEEP)
    d.ellipse([264, 154, 760, 614], fill=(234, 148, 12))
    d.ellipse([296, 184, 728, 584], fill=(242, 162, 20))
    d.ellipse([348, 232, 676, 536], fill=(248, 180, 36))

    # Glistening ghee tadka ribbon + jeera + red chili pods
    tadka = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    td = ImageDraw.Draw(tadka)
    td.arc([346, 232, 678, 536], start=15, end=215, fill=(217, 70, 12, 210), width=18)
    td.arc([396, 276, 628, 492], start=140, end=330, fill=(254, 240, 138, 190), width=12)
    tadka = tadka.filter(ImageFilter.GaussianBlur(3.0))
    layer = Image.alpha_composite(layer, tadka)
    d = ImageDraw.Draw(layer)

    rng = random.Random(31)
    for _ in range(38):
        ang = rng.uniform(0, math.tau)
        rad = rng.uniform(20, 175)
        jx = 512 + math.cos(ang) * rad
        jy = 384 + math.sin(ang) * rad * 0.9
        d.line([(jx - 5, jy - 2), (jx + 5, jy + 2)], fill=(92, 48, 16), width=4)

    # Two small roasted red chili pieces + center coriander
    for chx, chy in [(446, 336), (576, 424)]:
        d.ellipse([chx - 16, chy - 7, chx + 16, chy + 7], fill=CHILI_RED, outline=(127, 29, 29), width=2)
    draw_coriander_sprig(d, 512, 382, scale=1.75)

    res = Image.alpha_composite(canvas, layer)
    return draw_steam_wisps(res, [(468, 220), (540, 200)])


def gen_dish_rice() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.2)

    def draw_shadow(d, col, off):
        d.ellipse([204 + off[0], 102 + off[1], 820 + off[0], 666 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (10, 22), 24, 92)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Deep teal ceramic bowl for contrast with snowy white basmati rice
    cx, cy, rx, ry = 512, 384, 294, 268
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=TEAL, outline=TEAL_DARK, width=6)
    d.ellipse([cx - rx + 18, cy - ry + 16, cx + rx - 18, cy + ry - 16], fill=WHITE)
    d.ellipse([cx - rx + 32, cy - ry + 28, cx + rx - 32, cy + ry - 28], fill=(238, 242, 246))

    rng = random.Random(55)
    for _ in range(420):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 1)) * (rx - 52)
        gx = cx + math.cos(ang) * rad
        gy = cy + math.sin(ang) * rad * 0.90
        col = rng.choice([(255, 255, 255), (248, 250, 252), (241, 245, 249)])
        d.ellipse([gx - 10, gy - 4, gx + 10, gy + 4], fill=col, outline=(222, 228, 234), width=1)

    # Roasted cumin (jeera) flecks
    for _ in range(36):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 0.85)) * (rx - 64)
        jx = cx + math.cos(ang) * rad
        jy = cy + math.sin(ang) * rad * 0.88
        d.line([(jx - 5, jy - 2), (jx + 5, jy + 3)], fill=(120, 74, 34), width=4)

    draw_coriander_sprig(d, 512, 378, scale=1.55)
    res = Image.alpha_composite(canvas, layer)
    return draw_steam_wisps(res, [(480, 210), (546, 224)])


def gen_dish_roti() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.5)

    def draw_shadow(d, col, off):
        d.ellipse([194 + off[0], 98 + off[1], 830 + off[0], 670 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (12, 24), 24, 96)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Clean stoneware plate
    d.ellipse([204, 108, 820, 662], fill=(248, 250, 252), outline=STEEL_MID, width=6)
    d.ellipse([248, 146, 776, 624], fill=(238, 242, 246))

    # Stack of 3 warm golden phulka rotis
    for ox, oy, r in [(492, 412, 206), (528, 384, 204), (506, 356, 200)]:
        d.ellipse([ox - r, oy - int(r * 0.88), ox + r, oy + int(r * 0.88)], fill=(214, 154, 86), outline=(156, 100, 42), width=4)
        d.ellipse([ox - r + 18, oy - int(r * 0.88) + 16, ox + r - 18, oy + int(r * 0.88) - 16], fill=(232, 184, 118))

    # Authentic toasted blister spots & gentle ghee sheen on top roti
    for bx, by, br in [
        (430, 310, 18),
        (560, 294, 22),
        (590, 396, 20),
        (442, 422, 16),
        (510, 366, 24),
        (396, 366, 14),
    ]:
        d.ellipse([bx - br, by - int(br * 0.75), bx + br, by + int(br * 0.75)], fill=(138, 82, 32, 185))
    d.ellipse([446, 308, 566, 396], fill=(254, 240, 138, 70))

    return Image.alpha_composite(canvas, layer)


def gen_dish_sabzi() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.55)

    def draw_shadow(d, col, off):
        d.ellipse([204 + off[0], 102 + off[1], 820 + off[0], 666 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (10, 22), 24, 98)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    draw_steel_bowl(d, 512, 384, 294, 268, (186, 68, 22))
    d.ellipse([260, 152, 764, 616], fill=(194, 78, 24))

    rng = random.Random(88)
    # Golden spiced potato/paneer cubes
    for _ in range(20):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 0.86)) * 210
        vx = 512 + math.cos(ang) * rad
        vy = 384 + math.sin(ang) * rad * 0.88
        d.rounded_rectangle(
            [vx - 22, vy - 18, vx + 22, vy + 18],
            radius=8,
            fill=(245, 182, 66),
            outline=(180, 102, 24),
            width=3,
        )

    # Bright green peas
    for _ in range(34):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 0.88)) * 214
        vx = 512 + math.cos(ang) * rad
        vy = 384 + math.sin(ang) * rad * 0.88
        d.ellipse([vx - 11, vy - 11, vx + 11, vy + 11], fill=HERB_BRIGHT, outline=(14, 90, 40), width=2)

    # Carrot medallions & cauliflower florets
    for _ in range(14):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 0.84)) * 204
        vx = 512 + math.cos(ang) * rad
        vy = 384 + math.sin(ang) * rad * 0.88
        d.ellipse([vx - 15, vy - 13, vx + 15, vy + 13], fill=(234, 88, 12), outline=(154, 52, 18), width=2)
    for _ in range(12):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 0.80)) * 194
        vx = 512 + math.cos(ang) * rad
        vy = 384 + math.sin(ang) * rad * 0.88
        d.ellipse([vx - 18, vy - 15, vx + 18, vy + 15], fill=(254, 243, 199), outline=(217, 168, 86), width=2)

    draw_coriander_sprig(d, 512, 376, scale=1.65)
    res = Image.alpha_composite(canvas, layer)
    return draw_steam_wisps(res, [(474, 210), (548, 224)])


def gen_dish_kheer() -> Image.Image:
    canvas = make_wood_table_bg(FW, FH, warm_tint=0.15)

    def draw_shadow(d, col, off):
        d.ellipse([204 + off[0], 102 + off[1], 820 + off[0], 666 + off[1]], fill=col)

    canvas = add_soft_shadow(canvas, draw_shadow, (10, 22), 24, 92)
    layer = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    # Brass/gold-rimmed cream ceramic kheer bowl
    cx, cy, rx, ry = 512, 384, 294, 268
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(217, 158, 56), outline=(146, 92, 24), width=6)
    d.ellipse([cx - rx + 18, cy - ry + 16, cx + rx - 18, cy + ry - 16], fill=(254, 249, 231))
    d.ellipse([cx - rx + 34, cy - ry + 30, cx + rx - 34, cy + ry - 30], fill=(255, 250, 228))

    # Creamy saffron swirl (softly blended)
    saffron_glow = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    sgd = ImageDraw.Draw(saffron_glow)
    sgd.ellipse([316, 220, 708, 548], fill=(253, 236, 178, 175))
    sgd.arc([374, 272, 650, 496], start=15, end=275, fill=(250, 204, 21, 160), width=16)
    saffron_glow = saffron_glow.filter(ImageFilter.GaussianBlur(14))
    layer = Image.alpha_composite(layer, saffron_glow)
    d = ImageDraw.Draw(layer)

    rng = random.Random(64)
    # Soft creamy rice grains visible in kheer
    for _ in range(140):
        ang = rng.uniform(0, math.tau)
        rad = math.sqrt(rng.uniform(0, 1)) * 210
        gx = cx + math.cos(ang) * rad
        gy = cy + math.sin(ang) * rad * 0.88
        d.ellipse([gx - 6, gy - 3, gx + 6, gy + 3], fill=(255, 255, 255, 190), outline=(238, 224, 188), width=1)

    # Saffron strands
    for _ in range(18):
        ang = rng.uniform(0, math.tau)
        rad = rng.uniform(10, 136)
        sx = cx + math.cos(ang) * rad
        sy = cy + math.sin(ang) * rad * 0.85
        d.line([(sx - 10, sy - 3), (sx + 10, sy + 4)], fill=(217, 70, 12), width=4)

    # Slivered pistachios (vibrant green)
    for _ in range(22):
        ang = rng.uniform(0, math.tau)
        rad = rng.uniform(10, 136)
        px = cx + math.cos(ang) * rad
        py = cy + math.sin(ang) * rad * 0.85
        d.ellipse([px - 10, py - 5, px + 10, py + 5], fill=HERB_BRIGHT, outline=HERB_GREEN, width=2)

    # Toasted almond flakes & golden raisins
    for _ in range(14):
        ang = rng.uniform(0, math.tau)
        rad = rng.uniform(12, 130)
        ax = cx + math.cos(ang) * rad
        ay = cy + math.sin(ang) * rad * 0.85
        d.ellipse([ax - 13, ay - 7, ax + 13, ay + 7], fill=(254, 243, 199), outline=(180, 126, 62), width=2)
    for _ in range(6):
        ang = rng.uniform(0, math.tau)
        rad = rng.uniform(14, 96)
        rxp = cx + math.cos(ang) * rad
        ryp = cy + math.sin(ang) * rad * 0.85
        d.ellipse([rxp - 9, ryp - 7, rxp + 9, ryp + 7], fill=(161, 98, 28))

    return Image.alpha_composite(canvas, layer)


def main() -> None:
    clothing_generators = {
        "clothing_shirt.png": gen_shirt,
        "clothing_tshirt.png": gen_tshirt,
        "clothing_trousers.png": gen_trousers,
        "clothing_kurta.png": gen_kurta,
        "clothing_bedsheet.png": gen_bedsheet,
        "clothing_towel.png": gen_towel,
        "clothing_jacket.png": gen_jacket,
        "clothing_delicates.png": gen_delicates,
    }
    food_generators = {
        "meal_breakfast_poha.png": gen_breakfast_poha,
        "meal_lunch_thali.png": gen_lunch_thali,
        "meal_dinner_dal_roti.png": gen_dinner_dal_roti,
        "meal_snacks_chai.png": gen_snacks_chai,
        "dish_dal.png": gen_dish_dal,
        "dish_rice.png": gen_dish_rice,
        "dish_roti.png": gen_dish_roti,
        "dish_sabzi.png": gen_dish_sabzi,
        "dish_kheer.png": gen_dish_kheer,
    }

    for filename, fn in clothing_generators.items():
        finish_square(fn(), CATALOG_DIR / filename, size=384)
    for filename, fn in food_generators.items():
        finish_landscape(fn(), CATALOG_DIR / filename, w=512, h=384)

    print(
        f"Generated {len(clothing_generators)} clothing PNGs and "
        f"{len(food_generators)} food/dish PNGs in {CATALOG_DIR}"
    )


if __name__ == "__main__":
    main()
