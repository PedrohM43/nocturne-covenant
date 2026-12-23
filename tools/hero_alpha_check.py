#!/usr/bin/env python3
# Mede o alfa de cada cutout: porcentagem de corpo (alfa >= 200). Se o matte
# falhou, o fundo inteiro fica opaco e o quadro volta a aparecer no palco.
# O vex.webp nao vem de modelo: e a mascara desenhada de matte_vex.py, entao os
# numeros dele medem a area do desenho, nao a confianca de um recorte.
from pathlib import Path

from PIL import Image

CUT = Path(__file__).resolve().parent.parent / "assets" / "portraits" / "cut"

for f in sorted(CUT.glob("*.webp")):
	im = Image.open(f).convert("RGBA")
	a = im.getchannel("A")
	h = a.histogram()
	total = a.width * a.height
	corpo = sum(h[200:]) / total * 100.0
	vazio = sum(h[:10]) / total * 100.0
	print("%-12s %dx%d  corpo %.1f%%  vazio %.1f%%" % (f.name, im.width, im.height, corpo, vazio))
