#!/usr/bin/env python3
# Passada unica: mipmap no filtro das texturas reduzidas (retratos, artes de carta).
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")
pairs = [
	(
		"port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED\n\t\tvar idle_frames",
		"port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED\n"
		"\t\t# A folha do idle e 512 px reduzida a ~140: sem mipmap o retrato serrilha.\n"
		"\t\tport.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS\n"
		"\t\tvar idle_frames",
	),
	(
		"tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED\n\t\tvar enemy_id",
		"tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED\n"
		"\t\ttex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS\n"
		"\t\tvar enemy_id",
	),
	(
		"art_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED\n\t\t\tart_bg.texture",
		"art_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED\n"
		"\t\t\tart_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS\n"
		"\t\t\tart_bg.texture",
	),
	(
		"art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED\n\t\tart.texture = ThemeUI.load_tex_safe(art_path)\n\t\tart.modulate",
		"art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED\n"
		"\t\tart.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS\n"
		"\t\tart.texture = ThemeUI.load_tex_safe(art_path)\n"
		"\t\tart.modulate",
	),
]
for old, new in pairs:
	if old not in s:
		print("NAO ENCONTRADO:", old.splitlines()[0][:70])
		continue
	s = s.replace(old, new, 1)
	p.write_text(s, encoding="utf-8")
	print("ok", old.splitlines()[0][:50])
