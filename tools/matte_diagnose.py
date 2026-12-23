#!/usr/bin/env python3
# Diagnostico do matte dos herois que falharam (Vex, Sera). O isnet-anime numa
# copia clareada 4x preservou o fundo das duas (corpo 35% e 76%, vazio ~2%), o
# que devolve o retangulo ao palco. Aqui varias combinacoes sao medidas e as
# melhores ficam em tools/shots/matte/ para inspecao.
#
# Criterio: busto ocupa 25-50% do quadro; vazio (alfa < 10) acima de 40%.
from pathlib import Path

from PIL import Image, ImageEnhance

import io

from rembg import new_session, remove

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "portraits"
OUT = ROOT / "tools" / "shots" / "matte"

IDS = ("vex", "sera")
MODELOS = ("isnet-anime", "isnet-general-use", "u2net")
BRILHOS = (1.6, 4.0)


def recortar(base: Image.Image, session, brilho: float) -> Image.Image:
	buf = io.BytesIO()
	ImageEnhance.Brightness(base).enhance(brilho).save(buf, "PNG")
	saida = Image.open(io.BytesIO(remove(buf.getvalue(), session=session)))
	mask = saida.convert("RGBA").getchannel("A")
	fora = base.convert("RGBA")
	fora.putalpha(mask)
	return fora


def medir(im: Image.Image) -> tuple[float, float]:
	a = im.getchannel("A")
	h = a.histogram()
	total = a.width * a.height
	return 100.0 * sum(h[200:]) / total, 100.0 * sum(h[:10]) / total


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	for modelo in MODELOS:
		try:
			session = new_session(modelo)
		except Exception as exc:  # modelo indisponivel nesta instalacao
			print("PULA", modelo, exc)
			continue
		for cid in IDS:
			src = SRC / ("%s.webp" % cid)
			if not src.exists():
				print("AUSENTE", cid)
				continue
			base = Image.open(src).convert("RGB")
			for brilho in BRILHOS:
				im = recortar(base, session, brilho)
				corpo, vazio = medir(im)
				nota = "BOM" if (20.0 <= corpo <= 55.0 and vazio >= 30.0) else "ruim"
				nome = "%s_%s_b%.1f.webp" % (cid, modelo, brilho)
				im.save(OUT / nome, "WEBP", quality=92, method=6)
				print("%-28s corpo %5.1f%%  vazio %5.1f%%  %s" % (nome, corpo, vazio, nota))


if __name__ == "__main__":
	main()
