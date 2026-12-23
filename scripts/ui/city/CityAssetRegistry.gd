class_name CityAssetRegistry
extends RefCounted
## Registro de distritos de Véspera e dos assets da Fase 5.21.
## Os assets gráficos são produzidos por outro agente (NC_ASSETS_521) e
## copiados para res://assets/city/ pela ferramenta idempotente
## tools/city521_import_assets.ps1, que gera city_manifest.json e
## city_hotspots.json normalizados. Sem manifesto, a cidade usa os
## backgrounds existentes e as posições padrão abaixo (fallback visual).

const WORLD_SIZE := Vector2(2048.0, 1152.0)
const MANIFEST_PATH := "res://assets/city/city_manifest.json"
const HOTSPOTS_PATH := "res://assets/city/city_hotspots.json"
const FALLBACK_PANORAMA := "res://assets/backgrounds/town_kurogane.webp"

# tab: aba funcional existente (-1 = local ambiental, só descrição).
# pos: âncora normalizada no panorama (0..1), substituível pelo manifesto.
const DISTRICTS: Array = [
	{"id": "beacon_tower", "name": "Torre do Farol", "tab": 2, "pos": Vector2(0.13, 0.34),
		"accent": Color(0.42, 0.72, 1.0),
		"desc": "A chama azul que mantém Véspera visível para quem volta da Espiral. Construções e informações do Farol."},
	{"id": "cathedral", "name": "Catedral", "tab": -1, "pos": Vector2(0.24, 0.30),
		"accent": Color(0.80, 0.74, 0.58),
		"desc": "Velas acesas para nomes que a cidade quase esqueceu. Uma vela a mais, sempre, sem dono conhecido."},
	{"id": "ash_tavern", "name": "Taverna das Cinzas", "tab": 0, "pos": Vector2(0.31, 0.54),
		"accent": Color(0.92, 0.48, 0.42),
		"desc": "Personagens, conversas e encontros. O calor da lareira contra a névoa do Arco das Marés."},
	{"id": "order_archive", "name": "Arquivo da Ordem", "tab": -1, "pos": Vector2(0.38, 0.36),
		"accent": Color(0.62, 0.58, 0.50),
		"desc": "Livros de ronda, registros e páginas que faltam. A Ordem guarda o que a cidade não pode esquecer — e o que prefere."},
	{"id": "watcher_room", "name": "Quarto do Vigia", "tab": -1, "pos": Vector2(0.47, 0.22),
		"accent": Color(0.55, 0.62, 0.78),
		"desc": "Uma janela alta sobre os telhados. Daqui, o Vigia preserva o que viu — sem conhecer todas as respostas."},
	{"id": "city_council", "name": "Conselho da Cidade", "tab": -1, "pos": Vector2(0.55, 0.34),
		"accent": Color(0.78, 0.66, 0.42),
		"desc": "Onde as famílias cobram respostas e a Ordem ensaia as suas. As sessões raramente terminam em acordo."},
	{"id": "infirmary", "name": "Enfermaria", "tab": -1, "pos": Vector2(0.44, 0.58),
		"accent": Color(0.58, 0.78, 0.66),
		"desc": "Camas alinhadas, cheiro de ervas e sal. Quem volta da Espiral passa por aqui antes de voltar para casa."},
	{"id": "plaza_bonds", "name": "Praça dos Laços", "tab": 1, "pos": Vector2(0.50, 0.77),
		"accent": Color(0.86, 0.70, 0.46),
		"desc": "Eventos entre personagens: pares, tensões e encontros que mudam o esquadrão antes da incursão."},
	{"id": "night_market", "name": "Mercado Noturno", "tab": -1, "pos": Vector2(0.60, 0.66),
		"accent": Color(0.88, 0.58, 0.78),
		"desc": "Barracas que só abrem depois do sino. Vende-se de tudo, inclusive histórias — algumas verdadeiras."},
	{"id": "memory_forge", "name": "Forja de Memórias", "tab": 2, "pos": Vector2(0.69, 0.52),
		"accent": Color(1.0, 0.58, 0.30),
		"desc": "Evolução e preparação: a forja trabalha Cinzas de Memória em forma, fio e lembrança."},
	{"id": "forgotten_museum", "name": "Museu dos Esquecidos", "tab": -1, "pos": Vector2(0.76, 0.36),
		"accent": Color(0.66, 0.60, 0.74),
		"desc": "Objetos de quem não voltou, etiquetados à mão. A moeda de Vex costuma ficar aqui."},
	{"id": "veil_garden", "name": "Jardim do Véu", "tab": 0, "pos": Vector2(0.89, 0.47),
		"accent": Color(0.62, 0.52, 0.92),
		"desc": "Relacionamentos e encontros sob o véu violeta. Presentes do ciclo são colhidos aqui."},
	{"id": "city_walls", "name": "Muralhas", "tab": 3, "pos": Vector2(0.06, 0.62),
		"accent": Color(0.72, 0.68, 0.60),
		"desc": "Formação do esquadrão e início das expedições. Além da muralha, a Espiral espera."},
	{"id": "lower_docks", "name": "Cais Baixo", "tab": -1, "pos": Vector2(0.18, 0.82),
		"accent": Color(0.44, 0.66, 0.72),
		"desc": "Barcos pequenos, redes e a notícia que chega primeiro — e muda de forma a cada esquina."},
	{"id": "east_cistern", "name": "Cisterna do Leste", "tab": -1, "pos": Vector2(0.93, 0.70),
		"accent": Color(0.40, 0.62, 0.70),
		"desc": "Água escura sob a pedra. Às vezes um assobio de duas notas sobe pelo encanamento."},
	{"id": "iron_docks", "name": "Cais do Ferro", "tab": -1, "pos": Vector2(0.84, 0.84),
		"accent": Color(0.58, 0.52, 0.48),
		"desc": "Guindastes, trilhos e a fila que ninguém esquece. A Última Balsa partia daqui."},
]

var _manifest: Dictionary = {}
var _hotspot_overrides: Dictionary = {}
var manifest_loaded := false
var asset_count := 0


static func district_ids() -> Array:
	var out: Array = []
	for d in DISTRICTS:
		out.append(String(d["id"]))
	return out


static func district(id: String) -> Dictionary:
	for d in DISTRICTS:
		if String(d["id"]) == id:
			return d
	return {}


static func is_functional(id: String) -> bool:
	return int(district(id).get("tab", -1)) >= 0


func load_manifest() -> void:
	_manifest = _read_json(MANIFEST_PATH)
	manifest_loaded = not _manifest.is_empty()
	var assets: Array = _manifest.get("assets", [])
	asset_count = assets.size()
	var hs := _read_json(HOTSPOTS_PATH)
	for h in hs.get("hotspots", []):
		if typeof(h) == TYPE_DICTIONARY and h.has("id"):
			_hotspot_overrides[String(h["id"])] = h


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## Posição normalizada do distrito (manifesto do Muse tem prioridade).
func district_pos(id: String) -> Vector2:
	if _hotspot_overrides.has(id):
		var h: Dictionary = _hotspot_overrides[id]
		if h.has("center_uv") and (h["center_uv"] as Array).size() >= 2:
			var uv: Array = h["center_uv"]
			return Vector2(clampf(float(uv[0]), 0.0, 1.0),
				clampf(float(uv[1]), 0.0, 1.0))
		if h.has("x") and h.has("y"):
			return Vector2(clampf(float(h["x"]), 0.0, 1.0),
				clampf(float(h["y"]), 0.0, 1.0))
	return district(id).get("pos", Vector2(0.5, 0.5))


## Raio de clique normalizado (largura) vindo do manifesto, se houver.
func district_radius(id: String) -> float:
	if _hotspot_overrides.has(id):
		return clampf(float(_hotspot_overrides[id].get("w", 0.07)), 0.03, 0.20)
	return 0.07


## Caminho res:// de um asset do manifesto por tipo e distrito ("" se ausente).
func asset_path(kind: String, district_id: String = "") -> String:
	for a in _manifest.get("assets", []):
		if typeof(a) != TYPE_DICTIONARY:
			continue
		var k := String(a.get("kind", a.get("type", "")))
		var d := String(a.get("district", ""))
		if k == kind and (district_id == "" or d == district_id):
			var file := String(a.get("file", a.get("path", "")))
			if file != "" and ResourceLoader.exists(file):
				return file
	return ""


## Camadas do panorama vindas do manifesto, ordenadas por profundidade.
func panorama_layers() -> Array:
	var out: Array = []
	for a in _manifest.get("assets", []):
		if typeof(a) != TYPE_DICTIONARY:
			continue
		var k := String(a.get("kind", a.get("type", "")))
		if k in ["panorama", "layer", "background", "sky", "far", "mid", "foreground"]:
			var file := String(a.get("file", a.get("path", "")))
			if file != "" and ResourceLoader.exists(file):
				out.append({"file": file, "kind": k,
					"depth": float(a.get("depth", a.get("parallax", 1.0)))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["depth"]) < float(b["depth"]))
	return out


func interior_background(district_id: String) -> String:
	if _hotspot_overrides.has(district_id):
		var bg := "res://assets/city/" + String(
			_hotspot_overrides[district_id].get("background_path", ""))
		if ResourceLoader.exists(bg):
			return bg
	var p := asset_path("interior", district_id)
	if p != "":
		return p
	# Fallback: backgrounds existentes, tingidos por distrito na vista.
	match district_id:
		"ash_tavern", "veil_garden", "plaza_bonds":
			return "res://assets/backgrounds/campfire_sanctuary.webp"
		"memory_forge", "iron_docks":
			return "res://assets/backgrounds/obsidian_rift.webp"
		"night_market", "lower_docks":
			return "res://assets/backgrounds/mist_merchant.webp"
		_:
			return FALLBACK_PANORAMA

var _tex_cache: Dictionary = {}


## Polígono UV do distrito (manifesto do Muse), em coordenadas do mundo.
## Vazio quando o manifesto não traz polígono (fallback retangular).
func district_polygon(id: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _hotspot_overrides.has(id):
		var poly: Array = _hotspot_overrides[id].get("polygon_uv", [])
		for pt in poly:
			if typeof(pt) == TYPE_ARRAY and (pt as Array).size() >= 2:
				out.append(Vector2(clampf(float(pt[0]), 0.0, 1.0),
					clampf(float(pt[1]), 0.0, 1.0)) * WORLD_SIZE)
	return out


## Área do polígono (mundo²) — distritos menores têm prioridade de clique.
func district_polygon_area(id: String) -> float:
	var poly := district_polygon(id)
	if poly.size() < 3:
		return 1.0e12
	var a := 0.0
	for i in range(poly.size()):
		var p1 := poly[i]
		var p2 := poly[(i + 1) % poly.size()]
		a += p1.x * p2.y - p2.x * p1.y
	return absf(a) * 0.5


## Ícone ornamental do distrito (09_ui), "" se ausente.
func icon_path(id: String) -> String:
	var p := asset_path("icon", id)
	if p != "":
		return p
	if _hotspot_overrides.has(id):
		var ip := "res://assets/city/" + String(
			_hotspot_overrides[id].get("icon_path", ""))
		if ResourceLoader.exists(ip):
			return ip
	return ""


## Asset único por tipo + trecho do nome do arquivo ("" se ausente).
func asset_by_name(kind: String, name_part: String) -> String:
	for a in _manifest.get("assets", []):
		if typeof(a) != TYPE_DICTIONARY:
			continue
		if String(a.get("kind", "")) == kind:
			var file := String(a.get("file", ""))
			if file.contains(name_part) and ResourceLoader.exists(file):
				return file
	return ""


## Caminhos de uma sequência animada, ordenados por quadro.
func sequence_paths(seq: String) -> Array:
	var rows: Array = []
	for a in _manifest.get("assets", []):
		if typeof(a) == TYPE_DICTIONARY and String(a.get("sequence", "")) == seq:
			var file := String(a.get("file", ""))
			if file != "" and ResourceLoader.exists(file):
				rows.append({"frame": int(a.get("frame", 0)), "file": file})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["frame"]) < int(y["frame"]))
	var out: Array = []
	for r in rows:
		out.append(String(r["file"]))
	return out


## Texturas de uma sequência (cache); vazio sem manifesto/assets.
func load_sequence(seq: String) -> Array:
	if _tex_cache.has(seq):
		return _tex_cache[seq]
	var out: Array = []
	for path in sequence_paths(seq):
		var tex := ThemeUI.load_tex_safe(String(path))
		if tex != null:
			out.append(tex)
	_tex_cache[seq] = out
	return out


## Textura única por tipo+nome (cache); null se ausente.
func load_named(kind: String, name_part: String) -> Texture2D:
	var key := kind + ":" + name_part
	if _tex_cache.has(key):
		return _tex_cache[key]
	var tex: Texture2D = null
	var path := asset_by_name(kind, name_part)
	if path != "":
		tex = ThemeUI.load_tex_safe(path)
	_tex_cache[key] = tex
	return tex
