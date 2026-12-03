#!/usr/bin/env python3
"""Prepara las capas del personaje para el juego.

Lee el pack "Farm RPG - Tiny Asset Pack" (carpeta Character/Character/PNG) y, para
cada capa (piel, ojos, pelo, ropa, accesorios), recorta las hojas de "Idle" y "Walk"
al mismo formato que usa ActorFrames:

    idle: 4 columnas x 3 filas (abajo, arriba, lado-derecha)  -> 128 x 96
    walk: 6 columnas x 3 filas (abajo, arriba, lado-derecha)  -> 192 x 96

El resultado se guarda en asset_pack/Character/Layers/{idle,walk}/<capa>.png.
Uso:  python3 tools/character/preparar_capas.py "RUTA/Character/Character/PNG"
"""
import os
import sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "asset_pack", "Character", "Layers")

# (carpeta de origen, nombre de salida)
def layer_list(src_idle):
    out = []
    for i in range(1, 5):
        out.append((f"Skins/{i}.png", f"skin_{i}"))
    for style in ("Male", "Female"):
        for color in ("Black", "Blue", "Brown", "Green"):
            out.append((f"Eyes/{style}/{color}.png", f"eyes_{style.lower()}_{color.lower()}"))
    hairs = os.path.join(src_idle, "Hair's")
    for style in sorted(os.listdir(hairs)):
        for color in ("Black", "Blonde", "Brown", "Ginger"):
            out.append((f"Hair's/{style}/{color}.png", f"hair_{style.lower()}_{color.lower()}"))
    for color in ("Blue", "Green", "Pink", "Purple", "Red"):
        out.append((f"Clothers/Farm/{color}.png", f"outfit_{color.lower()}"))
    for color in ("Black", "Blonde", "Brown", "Ginger"):
        out.append((f"Acc/Beard/{color}.png", f"beard_{color.lower()}"))
    for i in range(1, 5):
        out.append((f"Acc/Elf/{i}.png", f"ears_{i}"))
    for color in ("Blue", "Green", "Pink", "Purple", "Red"):
        out.append((f"Acc/Butterfly/{color}.png", f"hat_bow_{color.lower()}"))
    hats = {"Beret": "beret", "Chicken": "chicken", "Cook": "cook", "Cow": "cow",
            "Deer": "deer", "Farm": "straw", "Frog": "frog", "Leprechaun": "leprechaun",
            "Pirate": "pirate", "Santa hat": "santa", "Wizard": "wizard"}
    for file, name in hats.items():
        out.append((f"Acc/{file}.png", f"hat_{name}"))
    out.append(("Acc/pirate eye patch.png", "face_eyepatch"))
    return out


def crop(sheet, blocks, cols):
    """blocks = columna inicial de (abajo, arriba, lado-derecha)."""
    result = Image.new("RGBA", (cols * 32, 96), (0, 0, 0, 0))
    for row, start in enumerate(blocks):
        for c in range(cols):
            frame = sheet.crop(((start + c) * 32, 0, (start + c + 1) * 32, 32))
            result.paste(frame, (c * 32, row * 32))
    return result


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    root = sys.argv[1]
    idle_dir = os.path.join(root, "1. Idle")
    walk_dir = os.path.join(root, "2. Walk")
    count = 0
    for sub, blocks, cols, folder in (
        (idle_dir, (0, 4, 8), 4, "idle"),
        (walk_dir, (0, 6, 12), 6, "walk"),
    ):
        out_dir = os.path.join(OUT, folder)
        os.makedirs(out_dir, exist_ok=True)
        for rel, name in layer_list(idle_dir):
            path = os.path.join(sub, rel)
            if not os.path.exists(path):  # en Walk "Santa hat" lleva mayúsculas
                path = os.path.join(sub, rel.replace("Santa hat", "Santa Hat"))
            sheet = Image.open(path).convert("RGBA")
            crop(sheet, blocks, cols).save(os.path.join(out_dir, name + ".png"))
            count += 1
    print(f"{count} capas escritas en {os.path.normpath(OUT)}")


if __name__ == "__main__":
    main()
