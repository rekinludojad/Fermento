#!/usr/bin/env python3
"""Deterministic 1024×1024 PizzApp Home Screen icons for iOS 18+/26/27."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
OUT = Path(__file__).resolve().parents[1] / "Assets.xcassets" / "AppIcon.appiconset"


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def mix(c1: tuple[int, int, int], c2: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return tuple(int(round(lerp(a, b, t))) for a, b in zip(c1, c2))


def vertical_gradient(top: tuple[int, int, int], bottom: tuple[int, int, int]) -> Image.Image:
    image = Image.new("RGB", (SIZE, SIZE))
    pixels = image.load()
    for y in range(SIZE):
        color = mix(top, bottom, y / (SIZE - 1))
        for x in range(SIZE):
            pixels[x, y] = color
    return image


def radial_glow(base: Image.Image, color: tuple[int, int, int], radius: int, alpha: int) -> Image.Image:
    overlay = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    cx = cy = SIZE // 2
    draw.ellipse((cx - radius, cy - radius + 40, cx + radius, cy + radius + 40), fill=(*color, alpha))
    overlay = overlay.filter(ImageFilter.GaussianBlur(radius=88))
    return Image.alpha_composite(base.convert("RGBA"), overlay).convert("RGB")


def arch_mask(outer: bool) -> Image.Image:
    mask = Image.new("L", (SIZE, SIZE), 0)
    draw = ImageDraw.Draw(mask)
    if outer:
        draw.rounded_rectangle((292, 168, 732, 470), radius=28, fill=255)
        draw.pieslice((292, 118, 732, 398), 180, 360, fill=255)
    else:
        draw.rounded_rectangle((352, 228, 672, 470), radius=18, fill=255)
        draw.pieslice((352, 176, 672, 392), 180, 360, fill=255)
    return mask


def draw_emblem(
    image: Image.Image,
    crust: tuple[int, int, int],
    crumb: tuple[int, int, int],
    arch: tuple[int, int, int],
    chamber: tuple[int, int, int],
    heat_top: tuple[int, int, int],
    heat_bottom: tuple[int, int, int],
    alveoli: tuple[int, int, int],
    topping_red: tuple[int, int, int],
    topping_green: tuple[int, int, int],
    glow: tuple[int, int, int] | None,
) -> Image.Image:
    canvas = image.convert("RGBA")
    if glow:
        halo = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        ImageDraw.Draw(halo).ellipse((230, 300, 794, 864), fill=(*glow, 78))
        canvas = Image.alpha_composite(canvas, halo.filter(ImageFilter.GaussianBlur(radius=34)))

    oven = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    oven_draw = ImageDraw.Draw(oven)
    oven.paste((*arch, 255), mask=arch_mask(True))
    oven.paste((*chamber, 255), mask=arch_mask(False))
    oven_draw.rounded_rectangle((392, 268, 632, 286), radius=9, fill=(*heat_top, 255))
    oven_draw.rounded_rectangle((392, 318, 632, 336), radius=9, fill=(*heat_bottom, 255))
    canvas = Image.alpha_composite(canvas, oven)

    pie = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(pie)
    draw.ellipse((214, 318, 810, 914), fill=(*crust, 255))
    draw.ellipse((318, 422, 706, 810), fill=(*crumb, 255))

    holes = [
        (292, 470, 28),
        (338, 392, 22),
        (430, 352, 26),
        (548, 348, 20),
        (646, 388, 26),
        (722, 468, 24),
        (746, 586, 22),
        (716, 704, 28),
        (622, 786, 24),
        (492, 812, 26),
        (368, 772, 22),
        (286, 680, 26),
        (268, 568, 20),
    ]
    for x, y, r in holes:
        draw.ellipse((x - r, y - r, x + r, y + r), fill=(*alveoli, 255))
        inset = max(5, r // 3)
        draw.ellipse((x - r + inset, y - r + inset - 1, x + r - inset - 2, y + r - inset - 3), fill=(*mix(alveoli, crumb, 0.42), 255))

    # Give the centre a few clear, warm toppings so the mark reads as pizza
    # at launcher size instead of looking like a plain dough ring.
    toppings = [
        (416, 505, 19, topping_red),
        (510, 478, 16, topping_green),
        (594, 520, 20, topping_red),
        (458, 586, 16, topping_green),
        (548, 606, 20, topping_red),
        (408, 684, 18, topping_red),
        (508, 710, 18, topping_green),
        (612, 680, 16, topping_green),
    ]
    for x, y, radius, color in toppings:
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=(*color, 255))
        if color == topping_green:
            draw.ellipse((x - radius // 3, y - radius // 2, x + radius // 3, y + radius // 2), fill=(*mix(color, crumb, 0.22), 255))
        else:
            draw.ellipse((x - radius // 3, y - radius // 3, x + radius // 3, y + radius // 3), fill=(*mix(color, crumb, 0.35), 255))

    draw.ellipse((372, 476, 652, 756), outline=(*mix(crumb, crust, 0.28), 170), width=8)
    canvas = Image.alpha_composite(canvas, pie)
    return canvas.convert("RGB")


def render_light() -> Image.Image:
    image = vertical_gradient((226, 118, 58), (176, 64, 38))
    image = radial_glow(image, (242, 176, 78), 430, 120)
    return draw_emblem(
        image,
        crust=(244, 206, 150),
        crumb=(255, 244, 226),
        arch=(86, 34, 22),
        chamber=(42, 18, 12),
        heat_top=(255, 214, 120),
        heat_bottom=(232, 112, 58),
        alveoli=(214, 138, 78),
        topping_red=(174, 62, 42),
        topping_green=(78, 111, 63),
        glow=(255, 196, 110),
    )


def render_dark() -> Image.Image:
    image = vertical_gradient((30, 23, 19), (11, 10, 9))
    image = radial_glow(image, (217, 93, 57), 390, 86)
    return draw_emblem(
        image,
        crust=(232, 154, 72),
        crumb=(247, 214, 150),
        arch=(217, 93, 57),
        chamber=(18, 12, 10),
        heat_top=(255, 214, 120),
        heat_bottom=(232, 112, 58),
        alveoli=(168, 78, 42),
        topping_red=(174, 62, 42),
        topping_green=(78, 111, 63),
        glow=(242, 159, 56),
    )


def render_tinted() -> Image.Image:
    image = Image.new("RGB", (SIZE, SIZE), (16, 16, 16))
    return draw_emblem(
        image,
        crust=(228, 228, 228),
        crumb=(255, 255, 255),
        arch=(176, 176, 176),
        chamber=(36, 36, 36),
        heat_top=(255, 255, 255),
        heat_bottom=(196, 196, 196),
        alveoli=(88, 88, 88),
        topping_red=(88, 88, 88),
        topping_green=(132, 132, 132),
        glow=None,
    )


def save_opaque(image: Image.Image, name: str) -> None:
    path = OUT / name
    image.convert("RGB").save(path, format="PNG", optimize=True)
    print(f"wrote {path} {image.size} RGB")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    save_opaque(render_light(), "AppIcon.png")
    save_opaque(render_dark(), "AppIcon-Dark.png")
    save_opaque(render_tinted(), "AppIcon-Tinted.png")


if __name__ == "__main__":
    main()
