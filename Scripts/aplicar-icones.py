#!/usr/bin/env python3
"""Copy IconesPersonalizados/*.png into the asset catalog as opaque 1024x1024 icons."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE_DIR = ROOT / "IconesPersonalizados"
ASSETS = ROOT / "GeradorNotificacoes" / "Assets.xcassets"

MAPPING = [
    ("icone-principal.png", "AppIcon.appiconset", "AppIcon.png", "PreviewAppIcon.imageset", "PreviewAppIcon.png"),
    ("icone-1.png", "Icone1.appiconset", "Icone1.png", "PreviewIcone1.imageset", "PreviewIcone1.png"),
    ("icone-2.png", "Icone2.appiconset", "Icone2.png", "PreviewIcone2.imageset", "PreviewIcone2.png"),
    ("icone-3.png", "Icone3.appiconset", "Icone3.png", "PreviewIcone3.imageset", "PreviewIcone3.png"),
    ("icone-4.png", "Icone4.appiconset", "Icone4.png", "PreviewIcone4.imageset", "PreviewIcone4.png"),
    ("icone-5.png", "Icone5.appiconset", "Icone5.png", "PreviewIcone5.imageset", "PreviewIcone5.png"),
    ("icone-6.png", "Icone6.appiconset", "Icone6.png", "PreviewIcone6.imageset", "PreviewIcone6.png"),
]


def ensure_pillow():
    try:
        from PIL import Image  # noqa: F401
        return True
    except ImportError:
        subprocess.check_call([sys.executable, "-m", "pip", "install", "pillow", "--quiet"])
        from PIL import Image  # noqa: F401
        return True


def convert_with_pillow(source: Path, destination: Path) -> None:
    from PIL import Image

    image = Image.open(source)
    image = image.convert("RGBA")
    width, height = image.size
    if width <= 0 or height <= 0:
        raise ValueError(f"Imagem inválida: {source}")

    side = max(width, height)
    square = Image.new("RGBA", (side, side), (255, 255, 255, 255))
    square.paste(image, ((side - width) // 2, (side - height) // 2), image)
    square = square.resize((1024, 1024), Image.Resampling.LANCZOS)

    opaque = Image.new("RGB", (1024, 1024), (255, 255, 255))
    opaque.paste(square, mask=square.split()[-1])
    destination.parent.mkdir(parents=True, exist_ok=True)
    opaque.save(destination, format="PNG", optimize=True)


def convert_with_sips(source: Path, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    temp = destination.with_suffix(".tmp.png")
    subprocess.check_call(["sips", "-s", "format", "png", str(source), "--out", str(temp)])
    subprocess.check_call(["sips", "-z", "1024", "1024", str(temp), "--out", str(destination)])
    temp.unlink(missing_ok=True)


def convert_icon(source: Path, destination: Path) -> None:
    try:
        convert_with_pillow(source, destination)
    except Exception as pillow_error:
        if shutil.which("sips"):
            print(f"Pillow falhou para {source.name} ({pillow_error}); usando sips.")
            convert_with_sips(source, destination)
        else:
            raise


def main() -> int:
    ensure_pillow()
    missing = [name for name, *_ in MAPPING if not (SOURCE_DIR / name).exists()]
    if missing:
        print("Arquivos ausentes em IconesPersonalizados/: " + ", ".join(missing))
        return 1

    for source_name, iconset, icon_file, preview_set, preview_file in MAPPING:
        source = SOURCE_DIR / source_name
        icon_dest = ASSETS / iconset / icon_file
        preview_dest = ASSETS / preview_set / preview_file
        convert_icon(source, icon_dest)
        shutil.copy2(icon_dest, preview_dest)
        print(f"{source_name} -> {icon_dest.relative_to(ROOT)} e {preview_dest.relative_to(ROOT)}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
