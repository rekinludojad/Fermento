#!/usr/bin/env python3
"""Render Fermento's standard, dark, and tinted icons from the brand artwork."""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageOps

SIZE = 1024
OUT = Path(__file__).resolve().parents[1] / "Assets.xcassets" / "AppIcon.appiconset"
BRAND = OUT.parent / "FermentoBrand.imageset" / "FermentoBrand.png"


def save_icon(image: Image.Image, name: str) -> None:
    image.convert("RGB").save(OUT / name, format="PNG", optimize=True)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    brand = Image.open(BRAND).convert("RGB")
    if brand.size != (SIZE, SIZE):
        brand = brand.resize((SIZE, SIZE), Image.Resampling.LANCZOS)

    save_icon(brand, "AppIcon.png")
    save_icon(brand, "AppIcon-Dark.png")
    save_icon(ImageOps.grayscale(brand), "AppIcon-Tinted.png")


if __name__ == "__main__":
    main()
