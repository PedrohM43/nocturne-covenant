#!/usr/bin/env python3
# Alfa do retrato do Vex: mascara desenhada, porque nenhum recorte automatico
# serve nesta arte.
#
# O retrato do Vex e uma cena inteira (neblina violeta, chuva, correntes) e o
# corpo e preto com brilho roxo. Testado e reprovado: isnet-anime preserva o
# quadro todo; isnet-general-use marca a neblina como corpo; birefnet devolve
# 70-80% de corpo; chave por luminancia nao separa (neblina mais clara que o
# casaco); chave por dominancia de roxo fura o cabelo; inundacao por gradiente
# vaza pela neblina e apaga a figura.
#
# Solucao: silhueta de duas elipses (cabeca estreita + ombros largos) com borda
# muito suave e a base dissolvida. A neblina que sobra fica escura e some no veu
# do palco; o que aparece e a figura saindo da propria sombra.
#
# Uso: python tools/matte_vex.py [saida] (padrao: assets/portraits/cut/vex.webp)
# Depois: godot --headless --path . --import
from pathlib import Path
import sys

import numpy as np

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "portraits" / "vex.webp"
SAIDA = ROOT / "assets" / "portraits" / "cut" / "vex.webp"

# (cx, cy, rx, ry) em fracao do quadro, medidos na arte.
ELIPSES = (
	(0.470, 0.240, 0.310, 0.260),  # cabeca e massa de cabelo
	(0.440, 0.680, 0.400, 0.340),  # torso, casaco e mao esquerda
	(0.700, 0.470, 0.150, 0.170),  # mao direita erguida com a adaga
)
# Borda larga: o raio e dividido por (1 - FEATHER) para o miolo opaco nao
# encolher. Borda curta deixa a elipse legivel como moldura.
FEATHER = 0.35
BASE_ATE = 0.80  # a partir daqui o alfa cai ate 0 no fim do quadro
# Recuo das bordas: a arte encosta no quadro, e qualquer alfa maior que zero na
# borda desenha a aresta reta da textura no palco. O recuo leva o alfa a zero
# antes da moldura da imagem e dissolve a chuva do canto.
RECUO = {"topo": 0.09, "esq": 0.07, "dir": 0.07}


def rampa_recuo(h: int, w: int) -> np.ndarray:
	ys = np.arange(h, dtype=np.float32) / h
	xs = np.arange(w, dtype=np.float32) / w
	topo = np.clip(ys / RECUO["topo"], 0.0, 1.0)
	esq = np.clip(xs / RECUO["esq"], 0.0, 1.0)
	dir_ = np.clip((1.0 - xs) / RECUO["dir"], 0.0, 1.0)
	rampa = np.minimum(topo[:, None], np.minimum(esq[None, :], dir_[None, :]))
	return rampa * rampa * (3.0 - 2.0 * rampa)


def elipse(h: int, w: int, cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
	ys = (np.arange(h, dtype=np.float32) / h - cy) / ry
	xs = (np.arange(w, dtype=np.float32) / w - cx) / rx
	d = np.sqrt(xs[None, :] ** 2 + ys[:, None] ** 2)
	t = np.clip((1.0 - d) / FEATHER, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


def main() -> None:
	saida = Path(sys.argv[1]) if len(sys.argv) > 1 else SAIDA
	im = Image.open(SRC).convert("RGB")
	rgb = np.asarray(im, dtype=np.float32) / 255.0
	h, w, _ = rgb.shape

	alfa = np.zeros((h, w), dtype=np.float32)
	for cx, cy, rx, ry in ELIPSES:
		alfa = np.maximum(alfa, elipse(
			h, w, cx, cy, rx / (1.0 - FEATHER), ry / (1.0 - FEATHER)))

	altura = np.arange(h, dtype=np.float32) / h
	queda = np.clip((1.0 - altura) / max(1e-5, 1.0 - BASE_ATE), 0.0, 1.0)
	queda = queda * queda * (3.0 - 2.0 * queda)
	alfa *= queda[:, None] * rampa_recuo(h, w)

	mask = Image.fromarray((alfa * 255.0).astype(np.uint8), "L")
	mask = mask.filter(ImageFilter.GaussianBlur(1.2))
	alfa = np.asarray(mask, dtype=np.float32) / 255.0

	out = Image.fromarray((rgb * 255.0).astype(np.uint8), "RGB").convert("RGBA")
	out.putalpha(mask)
	saida.parent.mkdir(parents=True, exist_ok=True)
	out.save(saida, "WEBP", quality=92, method=6)

	solido = 100.0 * float((alfa > 0.78).mean())
	vazio = 100.0 * float((alfa < 0.04).mean())
	print("%-12s corpo %5.1f%%  vazio %5.1f%%  %4d KB" % (
		saida.name, solido, vazio, saida.stat().st_size // 1024))


if __name__ == "__main__":
	main()
