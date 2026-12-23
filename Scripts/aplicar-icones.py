#!/usr/bin/env python3
"""Copy IconesPersonalizados images into the asset catalog as opaque 1024x1024 PNGs.

Uses only the Python standard library plus macOS tools (swift/sips). Never calls pip.
"""

from __future__ import annotations

import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE_DIR = ROOT / "IconesPersonalizados"
ASSETS = ROOT / "GeradorNotificacoes" / "Assets.xcassets"
SWIFT_CONVERTER = Path(__file__).resolve().parent / "converter-icone.swift"
PNG_SIG = b"\x89PNG\r\n\x1a\n"
SOURCE_EXTENSIONS = (".png", ".jpg", ".jpeg", ".webp")

MAPPING = [
    ("icone-principal", "AppIcon.appiconset", "AppIcon.png", "PreviewAppIcon.imageset", "PreviewAppIcon.png"),
    ("icone-1", "Icone1.appiconset", "Icone1.png", "PreviewIcone1.imageset", "PreviewIcone1.png"),
    ("icone-2", "Icone2.appiconset", "Icone2.png", "PreviewIcone2.imageset", "PreviewIcone2.png"),
    ("icone-3", "Icone3.appiconset", "Icone3.png", "PreviewIcone3.imageset", "PreviewIcone3.png"),
    ("icone-4", "Icone4.appiconset", "Icone4.png", "PreviewIcone4.imageset", "PreviewIcone4.png"),
    ("icone-5", "Icone5.appiconset", "Icone5.png", "PreviewIcone5.imageset", "PreviewIcone5.png"),
    ("icone-6", "Icone6.appiconset", "Icone6.png", "PreviewIcone6.imageset", "PreviewIcone6.png"),
]


def find_source(stem: str) -> Path | None:
    for extension in SOURCE_EXTENSIONS:
        candidate = SOURCE_DIR / f"{stem}{extension}"
        if candidate.is_file():
            return candidate
    return None


def png_info(path: Path) -> tuple[int, int, int] | None:
    data = path.read_bytes()
    if len(data) < 29 or data[:8] != PNG_SIG or data[12:16] != b"IHDR":
        return None
    width, height, _bit_depth, color_type = struct.unpack(">IIBB", data[16:26])
    has_trns = b"tRNS" in data
    return width, height, color_type if not has_trns else -1


def is_opaque_1024_png(path: Path) -> bool:
    info = png_info(path)
    return info == (1024, 1024, 2)


def copy_icon(source: Path, icon_dest: Path, preview_dest: Path) -> None:
    icon_dest.parent.mkdir(parents=True, exist_ok=True)
    preview_dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, icon_dest)
    shutil.copy2(source, preview_dest)


def convert_with_swift(source: Path, destination: Path) -> None:
    if not shutil.which("swift"):
        raise RuntimeError("swift não está disponível")
    if not SWIFT_CONVERTER.is_file():
        raise RuntimeError(f"Conversor Swift ausente: {SWIFT_CONVERTER}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    subprocess.check_call(["swift", str(SWIFT_CONVERTER), str(source), str(destination)])


def sips_dimension(path: Path, key: str) -> int:
    output = subprocess.check_output(["sips", "-g", key, str(path)], text=True)
    for line in output.splitlines():
        if key in line:
            return int(line.split(":")[-1].strip())
    raise RuntimeError(f"Não foi possível ler {key} de {path}")


def convert_with_sips(source: Path, destination: Path) -> None:
    if not shutil.which("sips"):
        raise RuntimeError("sips não está disponível")

    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temp_dir:
        temp_png = Path(temp_dir) / "icone.png"
        subprocess.check_call(["sips", "-s", "format", "png", str(source), "--out", str(temp_png)])
        width = sips_dimension(temp_png, "pixelWidth")
        height = sips_dimension(temp_png, "pixelHeight")
        side = min(width, height)
        if width != side or height != side:
            subprocess.check_call(["sips", "-c", str(side), str(side), str(temp_png)])
        subprocess.check_call(["sips", "-z", "1024", "1024", str(temp_png), "--out", str(destination)])

    if not is_opaque_1024_png(destination):
        # sips can keep an alpha channel; rewrite through Swift when possible.
        if shutil.which("swift"):
            convert_with_swift(destination, destination)
        if not is_opaque_1024_png(destination):
            raise RuntimeError(f"{destination} não ficou um PNG RGB 1024x1024 sem transparência")


def convert_icon(source: Path, destination: Path) -> None:
    errors: list[str] = []
    if shutil.which("swift"):
        try:
            convert_with_swift(source, destination)
            if is_opaque_1024_png(destination):
                return
            errors.append("swift gerou um PNG inválido")
        except Exception as error:  # noqa: BLE001 - fallback path must stay resilient
            errors.append(f"swift: {error}")

    if shutil.which("sips"):
        try:
            convert_with_sips(source, destination)
            return
        except Exception as error:  # noqa: BLE001
            errors.append(f"sips: {error}")

    detail = "; ".join(errors) if errors else "nem swift nem sips estão disponíveis"
    raise RuntimeError(f"Não foi possível converter {source.name}: {detail}")


def destinations_match(source: Path, icon_dest: Path, preview_dest: Path) -> bool:
    return (
        icon_dest.is_file()
        and preview_dest.is_file()
        and icon_dest.read_bytes() == source.read_bytes()
        and preview_dest.read_bytes() == source.read_bytes()
    )


def main() -> int:
    missing = [stem for stem, *_ in MAPPING if find_source(stem) is None]
    if missing:
        print("Arquivos ausentes em IconesPersonalizados/: " + ", ".join(f"{stem}.png/.jpg/.webp" for stem in missing))
        return 1

    for stem, iconset, icon_file, preview_set, preview_file in MAPPING:
        source = find_source(stem)
        assert source is not None
        icon_dest = ASSETS / iconset / icon_file
        preview_dest = ASSETS / preview_set / preview_file

        if is_opaque_1024_png(source):
            if destinations_match(source, icon_dest, preview_dest):
                print(f"{source.name}: já está pronto, nada a converter")
                continue
            copy_icon(source, icon_dest, preview_dest)
            print(f"{source.name}: PNG 1024x1024 opaco copiado sem reconversão")
            continue

        with tempfile.TemporaryDirectory() as temp_dir:
            converted = Path(temp_dir) / "icone.png"
            convert_icon(source, converted)
            if not is_opaque_1024_png(converted):
                print(f"{source.name}: a conversão não gerou um PNG RGB 1024x1024")
                return 1
            copy_icon(converted, icon_dest, preview_dest)
        print(f"{source.name} -> {icon_dest.relative_to(ROOT)} e {preview_dest.relative_to(ROOT)}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
