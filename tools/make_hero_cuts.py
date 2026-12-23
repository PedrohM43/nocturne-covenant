#!/usr/bin/env python3
# Gera o alfa dos retratos de heroi em assets/portraits/cut/.
#
# Por que existe: a arte veio em RGB e com fundo fotografico (gradiente cinza
# no topo). O luma_key nao separa esse fundo do casaco escuro e sobrava um
# retangulo sobre a neblina. O rembg fecha o alfa de verdade, mas nao serve para
# todos: a receita e por personagem (medida em matte_diagnose.py).
#
#   kaelen, rinne : isnet-anime sobre copia clareada 4x (arte quase preta; sem o
#                   clareamento o modelo nao acha o corpo).
#   sera          : isnet-general-use clareado 4x. O isnet-anime devolvia 76% de
#                   corpo com 1% de vazio, ou seja, quase o quadro todo opaco.
#
# Vex nao esta aqui de proposito: nenhum modelo separa a neblina roxa daquele
# retrato. Ele sai de tools/matte_vex.py, com mascara desenhada.
#
# Requer: pip install rembg. Sem recorte de bbox: repouso e pose precisam do
# mesmo quadro. Depois de gerar, rode `godot --headless --path . --import`: webp
# criado fora do editor NAO e visto por ResourceLoader.exists ate o import, e o
# palco cai no fallback antigo sem avisar.
from pathlib import Path

from PIL import Image

try:
	import io

	from PIL import ImageEnhance
	from rembg import new_session, remove
except ImportError as exc:
	raise SystemExit("falta rembg: pip install rembg (%s)" % exc)

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "portraits"
OUT = SRC / "cut"

# cid -> (modelo, brilho antes da inferencia)
RECEITA = (
	("kaelen", "isnet-anime", 4.0),
	("rinne", "isnet-anime", 4.0),
	("sera", "isnet-general-use", 4.0),
)


def gerar(cid: str, modelo: str, brilho: float, session) -> None:
	src = SRC / ("%s.webp" % cid)
	if not src.exists():
		print("AUSENTE", src.name)
		return
	base = Image.open(src).convert("RGB")
	buf = io.BytesIO()
	ImageEnhance.Brightness(base).enhance(brilho).save(buf, "PNG")
	mask = Image.open(io.BytesIO(remove(buf.getvalue(), session=session)))
	mask = mask.convert("RGBA").getchannel("A")
	out = base.convert("RGBA")
	out.putalpha(mask)
	dst = OUT / ("%s.webp" % cid)
	out.save(dst, "WEBP", quality=92, method=6)
	h = mask.histogram()
	total = mask.width * mask.height
	corpo = 100.0 * sum(h[200:]) / total
	vazio = 100.0 * sum(h[:10]) / total
	print("%-12s %-18s b%.1f  corpo %.0f%%  vazio %.0f%%  %4d KB" % (
		dst.name, modelo, brilho, corpo, vazio, dst.stat().st_size // 1024))


def main() -> None:
	OUT.mkdir(exist_ok=True)
	sessoes = {}
	for cid, modelo, brilho in RECEITA:
		if modelo not in sessoes:
			sessoes[modelo] = new_session(modelo)
		gerar(cid, modelo, brilho, sessoes[modelo])


if __name__ == "__main__":
	main()
