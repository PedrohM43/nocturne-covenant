#!/usr/bin/env python3
# Pre-visualiza o retrato no TAMANHO real do palco (o slot do heroi e 150x212)
# sobre a cor da neblina, e amplia 3x para julgar a borda.
#
# Uso: python tools/preview_slot.py <cut.webp> <saida.png> [cor_hex]
from pathlib import Path
import sys

import numpy as np

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PALCO = ROOT / "tools" / "shots" / "herois15.png"
LARGURA, ALTURA = 150, 212


def cor_do_palco() -> tuple[int, int, int]:
	# A neblina do palco tem gradiente: topo escuro, base clara. Uma cor unica
	# esconde a borda do retrato, entao o fundo e a rampa medida na captura.
	im = Image.open(PALCO).convert("RGB")
	topo = np.asarray(im.crop((610, 150, 750, 175)), dtype=np.float32)
	base = np.asarray(im.crop((610, 360, 750, 395)), dtype=np.float32)
	return (int(topo.reshape(-1, 3).mean(axis=0)[0]),
		int(topo.reshape(-1, 3).mean(axis=0)[1]),
		int(topo.reshape(-1, 3).mean(axis=0)[2]),
		int(base.reshape(-1, 3).mean(axis=0)[0]),
		int(base.reshape(-1, 3).mean(axis=0)[1]),
		int(base.reshape(-1, 3).mean(axis=0)[2]))


def fundo_em_rampa() -> Image.Image:
	topo, base = cor_do_palco()[:3], cor_do_palco()[3:]
	coluna = np.zeros((ALTURA, 1, 3), dtype=np.float32)
	for i in range(3):
		coluna[:, 0, i] = np.linspace(topo[i], base[i], ALTURA)
	return Image.fromarray(
		np.repeat(coluna, LARGURA, axis=1).astype(np.uint8), "RGB")


def main() -> None:
	if len(sys.argv) < 3:
		raise SystemExit("uso: preview_slot.py <cut.webp> <saida.png> [cor_hex]")
	entrada, saida = Path(sys.argv[1]), Path(sys.argv[2])
	if len(sys.argv) >= 4:
		h = sys.argv[3].lstrip("#")
		fundo = tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
		fundo_im = Image.new("RGB", (LARGURA, ALTURA), fundo)
	else:
		fundo_im = fundo_em_rampa()
		fundo = cor_do_palco()[:3]

	fig = Image.open(entrada).convert("RGBA")
	# KEEP_ASPECT_CENTERED: a arte encaixa na altura (212) e sobra largura.
	escala = ALTURA / fig.height
	novo = fig.resize((max(1, int(round(fig.width * escala))), ALTURA), Image.LANCZOS)
	fig = novo.crop(((novo.width - LARGURA) // 2, 0,
		(novo.width + LARGURA) // 2, ALTURA)) if novo.width >= LARGURA else novo

	fundo_im.paste(fig, (0, 0), fig)
	ampliado = fundo_im.resize((LARGURA * 4, ALTURA * 4), Image.NEAREST)
	saida.parent.mkdir(parents=True, exist_ok=True)
	ampliado.save(saida)
	print("%s  %s" % (saida.name, fundo))


if __name__ == "__main__":
	main()
