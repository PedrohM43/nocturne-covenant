extends Node

const TOTAL_FLOORS := 8

# Gera um mapa ramificado estilo Slay the Spire (8 andares: 1..8)
func generate_map() -> Array:
	var floors: Array = []

	# Andar 1: 3 nos iniciais de combate para escolha de rota
	var row1: Array = []
	for col in range(3):
		row1.append(_make_node(1, col, "combat", 0.22 + float(col) * 0.28))
	floors.append(row1)

	# Andares 2 a 7: 3 a 4 nos por andar
	for f in range(2, TOTAL_FLOORS):
		var count := 3 if (f % 2 == 1 or f == 7) else 4
		var row: Array = []
		for col in range(count):
			var nx := (float(col) + 0.5) / float(count)
			nx = clampf(nx + randf_range(-0.04, 0.04), 0.14, 0.86)
			var rtype := _pick_room_type(f, col, count)
			row.append(_make_node(f, col, rtype, nx))
		floors.append(row)

	# Andar 8: Chefe unico
	var row8: Array = [_make_node(8, 0, "boss", 0.5)]
	floors.append(row8)

	# Conectar arestas entre andares f -> f+1 sem cruzamentos extremos
	for fi in range(floors.size() - 1):
		var curr: Array = floors[fi]
		var nxt: Array = floors[fi + 1]
		var incoming_counts: Array = []
		for _j in range(nxt.size()):
			incoming_counts.append(0)

		for i in range(curr.size()):
			var cnode: Dictionary = curr[i]
			var cx: float = float(cnode["x"])
			# Ordenar nos do proximo andar por proximidade em x
			var scored: Array = []
			for j in range(nxt.size()):
				var dist: float = absf(float(nxt[j]["x"]) - cx)
				scored.append({"idx": j, "dist": dist})
			scored.sort_custom(func(a, b): return a["dist"] < b["dist"])

			var links := 1 if nxt.size() == 1 else (2 if randf() < 0.55 else 1)
			for k in range(mini(links, scored.size())):
				var target_idx: int = int(scored[k]["idx"])
				var target_id: String = String(nxt[target_idx]["id"])
				if not cnode["next"].has(target_id):
					cnode["next"].append(target_id)
					incoming_counts[target_idx] += 1

		# Garantir que todo no do proximo andar tenha pelo menos 1 entrada
		for j in range(nxt.size()):
			if incoming_counts[j] == 0:
				var best_i := 0
				var best_d := 99.0
				var tx: float = float(nxt[j]["x"])
				for i in range(curr.size()):
					var d: float = absf(float(curr[i]["x"]) - tx)
					if d < best_d:
						best_d = d
						best_i = i
				var target_id: String = String(nxt[j]["id"])
				if not curr[best_i]["next"].has(target_id):
					curr[best_i]["next"].append(target_id)

	return floors


func _make_node(floor_num: int, col: int, rtype: String, nx: float) -> Dictionary:
	return {
		"id": "f%d_n%d" % [floor_num, col],
		"floor": floor_num,
		"col": col,
		"type": rtype,
		"x": nx,
		"next": [],
		"cleared": false
	}


func _pick_room_type(floor_num: int, col: int, total_cols: int) -> String:
	if floor_num == 7:
		# Pre-chefe: sempre Fogueira ou Mercador garantidos
		if col == 0:
			return "campfire"
		if col == total_cols - 1:
			return "shop"
		return "campfire" if randf() < 0.6 else "elite"
	if floor_num == 4 and col == 1:
		return "elite"
	if floor_num == 3 and col == 2:
		return "event"
	if floor_num == 5 and col == 0:
		return "shop"

	var roll := randf()
	if floor_num <= 2:
		if roll < 0.62:
			return "combat"
		elif roll < 0.85:
			return "event"
		else:
			return "shop"
	else:
		if roll < 0.42:
			return "combat"
		elif roll < 0.60:
			return "event"
		elif roll < 0.76:
			return "elite"
		elif roll < 0.90:
			return "campfire"
		else:
			return "shop"


func get_room_label(rtype: String) -> String:
	match rtype:
		"combat":
			return "Combate"
		"elite":
			return "Elite"
		"event":
			return "Evento Sombrio"
		"campfire":
			return "Fogueira"
		"shop":
			return "Mercador"
		"boss":
			return "Chefe"
	return "Sala"


func get_room_icon_char(rtype: String) -> String:
	match rtype:
		"combat":
			return "⚔"
		"elite":
			return "☠"
		"event":
			return "?"
		"campfire":
			return "🔥"
		"shop":
			return "◈"
		"boss":
			return "♛"
	return "•"


func get_room_color(rtype: String) -> Color:
	match rtype:
		"combat":
			return Color(0.84, 0.34, 0.36)
		"elite":
			return Color(0.88, 0.22, 0.56)
		"event":
			return Color(0.56, 0.48, 0.94)
		"campfire":
			return Color(0.96, 0.58, 0.24)
		"shop":
			return Color(0.26, 0.80, 0.84)
		"boss":
			return Color(0.95, 0.78, 0.26)
	return Color(0.7, 0.7, 0.7)
