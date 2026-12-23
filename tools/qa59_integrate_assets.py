#!/usr/bin/env python3
"""Fase 5.9 - integra os 178 assets da ProducaoVisual57 na copia p1_MUSE_59.
Somente escreve dentro da copia. Originais em build/ProducaoVisual57 preservados.
Saidas:
  assets/portraits/motion/<cid>/seq/<categoria>/<nome>.webp   (108)
  assets/ui/cards59/frame_*.webp / overlay_*.webp             (6+8)
  assets/fx/cards59/particles/<nome>.webp                     (8)
  assets/fx/cards59/<efeito>_sheet.webp  (6 folhas x 8 quadros = 48)
  build/Muse59/relatorios/rastreabilidade_178.csv
  build/Muse59/relatorios/alinhamento_seq59.json
"""
import csv
import json
import os
import statistics
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "build", "ProducaoVisual57")
MANIFEST = os.path.join(SRC, "manifest", "assets_manifest.json")


def despill_and_clean(im: Image.Image) -> Image.Image:
    import numpy as np

    arr = np.array(im.convert("RGBA")).astype(np.int16)
    r, g, b, a = arr[..., 0], arr[..., 1], arr[..., 2], arr[..., 3]
    # Resíduo de chroma verde (franja/renda da Sera): limita G ao maior
    # entre R e B quando o verde domina de forma não natural.
    mask = (a >= 8) & (g > r + 16) & (g > b + 16)
    arr[..., 1] = np.where(mask, np.maximum(r, b) + 8, g)
    arr[a < 8] = 0
    return Image.fromarray(arr.astype("uint8"), "RGBA")


def bbox_and_mass(im: Image.Image):
    alpha = im.getchannel("A")
    mask = alpha.point(lambda v: 255 if v > 16 else 0)
    bbox = mask.getbbox()
    # Centro de massa horizontal (amostragem a cada 4 px).
    small = alpha.resize((max(1, im.width // 4), max(1, im.height // 4)))
    sp = small.load()
    total = 0.0
    cx = 0.0
    for y in range(small.height):
        for x in range(small.width):
            v = sp[x, y]
            if v > 16:
                total += v
                cx += x * 4 * v
    cx = cx / total if total > 0 else im.width / 2.0
    return bbox, cx


def save_webp(im: Image.Image, dest: str) -> int:
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    im.save(dest, "WEBP", quality=95, alpha_quality=100, method=4)
    return os.path.getsize(dest)


def main() -> int:
    data = json.load(open(MANIFEST, encoding="utf-8"))
    assets = data["assets"]
    assert len(assets) == 178, len(assets)
    rows = []
    alignment = {}
    # Referência de base/massa por herói: pose existente 05_recover.
    refs = {}
    for cid in ("rinne", "kaelen", "sera", "vex"):
        ref_path = os.path.join(ROOT, "assets", "portraits", "motion", cid, "05_recover.png")
        rim = Image.open(ref_path).convert("RGBA")
        rbbox, rcx = bbox_and_mass(rim)
        refs[cid] = {"bbox": rbbox, "cx": rcx, "canvas": rim.size}
        alignment[cid] = {}

    effect_frames = {}
    for a in assets:
        src = os.path.join(SRC, a["path"].replace("/", os.sep))
        assert os.path.exists(src), src
        im = despill_and_clean(Image.open(src))
        cat = a["category"]
        cid = a["character"]
        if cid != "-":
            dest_rel = f"assets/portraits/motion/{cid}/seq/{cat}/{os.path.splitext(a['name'])[0]}.webp"
            dest = os.path.join(ROOT, dest_rel.replace("/", os.sep))
            size = save_webp(im, dest)
            bbox, cx = bbox_and_mass(im)
            ref = refs[cid]
            # Alinhamento: base do desenho na mesma linha da pose de referência
            # (amortecido) e centro de massa puxado 45% rumo ao eixo do herói.
            off_y = (ref["bbox"][3] - bbox[3]) * 0.85 if bbox else 0.0
            off_x = (ref["cx"] - cx) * 0.45
            off_x = max(-20.0, min(20.0, off_x))
            off_y = max(-26.0, min(26.0, off_y))
            key = f"{cat}/{os.path.splitext(a['name'])[0]}"
            alignment[cid][key] = {
                "bbox": bbox, "cx": round(cx, 1),
                "offset": [round(off_x, 1), round(off_y, 1)],
                "canvas": im.size,
            }
            rows.append([a["path"], dest_rel, "integrado", "sequencia " + cat, size])
        elif cat == "card_frame":
            dest_rel = f"assets/ui/cards59/{os.path.splitext(a['name'])[0]}.webp"
            size = save_webp(im, os.path.join(ROOT, dest_rel.replace("/", os.sep)))
            rows.append([a["path"], dest_rel, "integrado", "moldura de carta", size])
        elif cat == "card_overlay":
            dest_rel = f"assets/ui/cards59/overlay_{os.path.splitext(a['name'])[0]}.webp"
            size = save_webp(im, os.path.join(ROOT, dest_rel.replace("/", os.sep)))
            rows.append([a["path"], dest_rel, "integrado", "overlay aditivo", size])
        elif cat == "particle":
            dest_rel = f"assets/fx/cards59/particles/{os.path.splitext(a['name'])[0]}.webp"
            size = save_webp(im, os.path.join(ROOT, dest_rel.replace("/", os.sep)))
            rows.append([a["path"], dest_rel, "integrado", "particula texturizada", size])
        elif cat.startswith("card_effect:"):
            eff = cat.split(":", 1)[1]
            effect_frames.setdefault(eff, []).append((a, im))
        else:
            raise ValueError(cat)

    for eff, frames in sorted(effect_frames.items()):
        frames.sort(key=lambda t: t[0]["frame"])
        assert len(frames) == 8, (eff, len(frames))
        sheet = Image.new("RGBA", (512 * 8, 512), (0, 0, 0, 0))
        for i, (_a, im) in enumerate(frames):
            sheet.paste(im, (i * 512, 0))
        dest_rel = f"assets/fx/cards59/{eff}_sheet.webp"
        size = save_webp(sheet, os.path.join(ROOT, dest_rel.replace("/", os.sep)))
        for a, _im in frames:
            rows.append([a["path"], dest_rel, "integrado",
                         f"spritesheet quadro {a['frame']}/8", size // 8])

    rows.sort(key=lambda r: r[0])
    assert len(rows) == 178, len(rows)
    rel_dir = os.path.join(ROOT, "build", "Muse59", "relatorios")
    os.makedirs(rel_dir, exist_ok=True)
    with open(os.path.join(rel_dir, "rastreabilidade_178.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["origem_producao57", "destino_integrado", "estado", "uso", "bytes_aprox"])
        w.writerows(rows)
    with open(os.path.join(rel_dir, "alinhamento_seq59.json"), "w", encoding="utf-8") as f:
        json.dump({"refs": {k: {"bbox": v["bbox"], "cx": round(v["cx"], 1), "canvas": v["canvas"]}
                             for k, v in refs.items()},
                   "frames": alignment}, f, indent=1, ensure_ascii=False)
    total = sum(r[4] for r in rows)
    print(f"OK 178 assets integrados; bytes webp aprox={total} ({total/1048576:.1f} MiB)")
    for cid in alignment:
        offs = [v["offset"] for v in alignment[cid].values()]
        print(cid, "frames", len(offs),
              "off_x", round(min(o[0] for o in offs), 1), round(max(o[0] for o in offs), 1),
              "off_y", round(min(o[1] for o in offs), 1), round(max(o[1] for o in offs), 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
