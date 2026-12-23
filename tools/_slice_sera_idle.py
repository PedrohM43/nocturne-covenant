#!/usr/bin/env python3
# Fatiar a folha do idle da Sera (3072x1024 = 4 celulas de 768x1024) para o
# formato das outras folhas de heroi: quadros quadrados de 512 px numa tira
# horizontal (2048x512). O corte quadrado pega cabeca e ombros; o painel do
# retrato recorta com KEEP_ASPECT_COVERED, entao 3:4 desperdicaria altura.
from pathlib import Path

from PIL import Image

SRC = Path("assets/_raw/sera_idle/sera_idle_full.png")
DST = Path("assets/anim/heroes/sera_idle.webp")
FRAMES = 4
CELL = 512

img = Image.open(SRC).convert("RGB")
w, h = img.size
fw = w // FRAMES
print("folha", w, "x", h, "celula", fw, "x", h)

out = Image.new("RGB", (CELL * FRAMES, CELL), (0, 0, 0))
for i in range(FRAMES):
	celula = img.crop((i * fw, 0, (i + 1) * fw, h))
	# Quadrado a partir do topo: o rosto fica no primeiro terco da celula.
	celula = celula.crop((0, 0, fw, fw)) if fw <= h else celula.crop((0, 0, h, h))
	out.paste(celula.resize((CELL, CELL), Image.LANCZOS), (i * CELL, 0))

DST.parent.mkdir(parents=True, exist_ok=True)
out.save(DST, "WEBP", quality=90, method=6)
print("salvo", DST, DST.stat().st_size, "bytes", out.size)
