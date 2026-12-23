extends Control
## A mesma linguagem do duelo D4 para cartas reais da campanha.
## A arte fica na base e acompanha as animações do botão de BattleView.
## Título, cristal e valor são controles separados para manter o texto nítido.
const DuelCard := preload("res://scripts/d1/Card.gd")
const IVORY := Color("fff3dc")
const PALE := Color("a9ebff")
const ROSE := Color("ffc1c6")

var _font := FontVariation.new()
var _title: Label
var _compact: Label
var _cost: Label
var _badge: Control
var _crystal: TextureRect
var _plaque: TextureRect
var _number: Label
var _number_box: PanelContainer
var _extra: Label
var _owner: Label
var _ink: ShaderMaterial
var _paint: ShaderMaterial
var _heading := ""
var _phase := 0.0
var _prior_size := Vector2i.ZERO
var _focus := false
var _button: Button


func _part(host: Control, node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(node)


func _ornament(host: Control, tex: Texture2D) -> TextureRect:
	var node := TextureRect.new()
	node.texture = tex
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_part(host, node)
	return node


func _label(host: Control, pts: int, serif := true) -> Label:
	var node := Label.new()
	if serif:
		node.add_theme_font_override("font", _font)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.clip_text = true
	node.add_theme_font_size_override("font_size", pts)
	node.add_theme_color_override("font_color", IVORY)
	node.add_theme_color_override("font_outline_color", Color("100913"))
	node.add_theme_constant_override("outline_size", 3)
	node.add_theme_constant_override("line_spacing", -3)
	node.add_theme_constant_override("shadow_offset_x", 0)
	node.add_theme_constant_override("shadow_offset_y", 1)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_part(host, node)
	return node


func _ink_duel(art: TextureRect, id: String) -> void:
	# As cinco cartas aprovadas mantêm o material, a pintura e a luz da D4.
	_ink = ShaderMaterial.new()
	_ink.shader = DuelCard.FACE
	_ink.set_shader_parameter("hand_trim", true)
	_ink.set_shader_parameter("normal_frame", DuelCard.NORMAL)
	_ink.set_shader_parameter("active_frame", DuelCard.SELECTED)
	_ink.set_shader_parameter("accent", DuelCard.TINT[id])
	var path := DuelCard.ART + id + "/"
	for key in DuelCard.LAYERS:
		_ink.set_shader_parameter(key, DuelCard._art_file(path + DuelCard.LAYERS[key] + ".png"))
	if id == "rinne_calm_breath":
		_ink.set_shader_parameter("has_reflections", true)
		_ink.set_shader_parameter("lighting_tex", DuelCard._art_file(path + "iluminacao.png"))
		_ink.set_shader_parameter("reflection_tex", DuelCard._art_file(path + "reflexos.png"))
	_phase = float(id.hash() % 567) * 0.01
	_ink.set_shader_parameter("phase", _phase)
	# card_face.gdshader reserva 32 px para o halo ao redor de 216 × 308.
	# Ajustar pela âncora, inclusive ao refluírem as oito cartas.
	var paper := ColorRect.new()
	paper.material = _ink
	_part(art, paper)
	paper.anchor_left = -32.0 / 216.0
	paper.anchor_top = -32.0 / 308.0
	paper.anchor_right = 1.0 - paper.anchor_left
	paper.anchor_bottom = 1.0 - paper.anchor_top
	art.self_modulate.a = 0.0


func _ink_campaign(art: TextureRect, id: String, reduced: bool) -> void:
	if not CardLayerProfile.is_layered(id):
		return
	var layers := CardLayeredArt.new()
	if not layers.setup(id, reduced):
		layers.free()
		return
	_part(art, layers)
	_paint = layers._mat
	_button.set_meta("layered_art", layers)
	# A camada final é opaca. A curva deve ser aplicada nela, e não apenas
	# no fundo que serve de reserva quando o desenho em camadas não existe.
	var grade: ShaderMaterial = _button.get_meta("grade_mat", null)
	var gain := float(grade.get_shader_parameter("exposure")) if grade != null else 1.24
	_paint.set_shader_parameter("hand_gain", gain)


func mount(button: Button, id: String, deny_tex: Texture2D, reduced: bool) -> void:
	_button = button
	_font.base_font = DuelCard.SERIF
	_font.variation_opentype = {0x77676874: 660}
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(self)
	button.set_meta("front_box", self)
	var art: TextureRect = button.get_meta("art_bg", null)
	var frame: TextureRect = button.get_meta("frame59")
	var shade: TextureRect = button.get_meta("top_shade")
	if art != null and DuelCard.TINT.has(id):
		button.set_meta("d6_duel", true)
		button.clip_contents = false # A coroa da carta em foco ultrapassa o topo.
		frame.hide()
		shade.hide()
		_ink_duel(art, id)
	else:
		if art != null:
			_ink_campaign(art, id, reduced)
		# Retira só o respiro externo da moldura dourada original.
		var gold := AtlasTexture.new()
		gold.atlas = DuelCard.NORMAL
		gold.region = Rect2(54, 68, 915, 1432)
		frame.texture = gold
		frame.modulate = Color(1.19, 1.15, 1.09, 1.0)
		frame.material = null

	_badge = Panel.new()
	_part(self, _badge)
	button.set_meta("cost_badge", _badge)
	var flash := StyleBoxFlat.new()
	flash.bg_color = Color.TRANSPARENT
	flash.set_corner_radius_all(12)
	_badge.add_theme_stylebox_override("panel", flash)
	button.set_meta("cost_style", flash)
	_crystal = _ornament(_badge, DuelCard.CRYSTAL)
	_crystal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cost = _label(_badge, 22)
	_cost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cost.offset_bottom = -3
	button.set_meta("cost_lbl", _cost)
	if deny_tex:
		var deny_ring := _ornament(_badge, deny_tex)
		deny_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		deny_ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		deny_ring.modulate = Color(1.0, 0.68, 0.60)
		deny_ring.hide()
		button.set_meta("deny_ring", deny_ring)

	_title = _label(self, 16)
	_compact = _label(self, 13)
	_compact.hide()
	button.set_meta("title", _title)
	button.set_meta("compact_title", _compact)
	_owner = _label(self, 11, false)
	_owner.hide()
	_extra = _label(self, 11, false)
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0.035, 0.022, 0.048, 0.86)
	strip.set_corner_radius_all(7)
	_extra.add_theme_stylebox_override("normal", strip)
	_plaque = _ornament(self, DuelCard.PLAQUE)
	_number_box = PanelContainer.new()
	_number_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_part(self, _number_box)
	_number = _label(_number_box, 21)
	button.set_meta("desc_panel", _number_box)
	button.set_meta("desc_lbl", _number)
	resized.connect(_layout)


func _write_value(card: Dictionary, plan: Dictionary, break_damage: int) -> void:
	var values: Array[int] = []
	for target in plan["targets"]:
		var amount := break_damage if target["breaks"] else 0
		for hit in target["hits"]:
			amount += int(hit)
		values.append(amount)
	var shield := int(plan["shield"])
	var draw := int(card.get("draw", 0))
	var ap := int(card.get("energy", 0))
	var hits := int(card.get("hits", 1))
	var value := ""
	var effects: Array[String] = []
	if card.get("trauma", false):
		value = "−4"
		effects.append("PV se ficar")
		effects.append("+8 estresse")
	elif not values.is_empty():
		value = str(values[0])
		if plan["aoe"]:
			effects.append("Área")
			if values.min() != values.max():
				value = "%d–%d" % [values.min(), values.max()]
		if hits > 1:
			effects.append("%d golpes" % hits)
		if shield:
			effects.append("+%d escudo" % shield)
	elif shield:
		value = "+%d" % shield
	elif ap:
		value = "+%d" % ap
		effects.append("PA")
	elif draw:
		value = "+%d" % draw
		effects.append("Compra")
	if draw and (shield or not values.is_empty()):
		effects.append("+%d carta%s" % [draw, "s" if draw > 1 else ""])
	if int(card.get("next_atk_bonus", 0)) > 0:
		effects.append("+%d ataque" % int(card["next_atk_bonus"]))
	if int(card.get("corrosion", 0)) > 0:
		effects.append("%d corrosão" % int(card["corrosion"]))
	if int(card.get("vulnerable", 0)) > 0:
		effects.append("%d vulnerável" % int(card["vulnerable"]))
	var stress := int(plan["stress"])
	if stress > 0:
		var source := String(plan["owner"])
		if not GameState.stress.has(source) and not GameState.selected_squad.is_empty():
			source = String(GameState.selected_squad[0])
		effects.append("+%d estresse" % GameState.preview_stress_delta(source, stress))
	if int(plan["stress_all"]) < 0:
		effects.append("−%d estresse" % absi(int(plan["stress_all"])))
	if card.get("exhaust", false):
		effects.append("Exaure")
	_number.text = value if not value.is_empty() else "✦"
	_number.set_meta("summary", _number.text)
	_number.set_meta("full", String(card["desc"]))
	_extra.set_meta("effects", effects)
	_extra.visible = not effects.is_empty()
	_extra.add_theme_color_override("font_color", PALE if plan["stress_all"] < 0 else (ROSE if stress > 0 else IVORY))


func sync(card: Dictionary, plan: Dictionary, break_damage: int, owner_name: String) -> void:
	var epi := bool(card.get("epiphany", false))
	var playable := bool(_button.get_meta("can_play"))
	_heading = String(card["name"]).to_upper()
	_cost.text = "✦" if epi else str(plan["cost"])
	_cost.add_theme_color_override("font_color", Color.WHITE if playable else Color("ff9588"))
	_crystal.modulate = Color("ffdf73") if epi else (Color.WHITE if playable else Color("e495a3"))
	_owner.text = owner_name.to_upper() + (" · SINERGIA" if card.get("synergy", false) else "")
	var accent: Color = _button.get_meta("accent")
	_owner.add_theme_color_override("font_color", accent.lightened(0.55))
	if _ink:
		_ink.set_shader_parameter("available", 1.0 if playable else 0.43)
	if _paint:
		_paint.set_shader_parameter("hand_available", 1.0 if playable else 0.0)
	_write_value(card, plan, break_damage)
	_prior_size = Vector2i.ZERO
	_layout()


func _fit_label(label: Label, rect: Rect2, pts: int, minimum: int) -> void:
	var font := label.get_theme_font("font")
	while pts > minimum and font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pts).x > rect.size.x - 1.0:
		pts -= 1
	label.add_theme_font_size_override("font_size", pts)
	label.position = rect.position
	label.size = rect.size


func _layout() -> void:
	if not _title or _heading.is_empty() or size.x < 2.0:
		return
	var pixels := Vector2i(size.round())
	if pixels == _prior_size:
		return
	_prior_size = pixels
	var w := float(pixels.x)
	var h := float(pixels.y)
	var mid := w * 0.5
	var tight := w < 120.0
	var crystal_w := clampf(w * 0.225, 26.0, 35.0)
	var crystal_h := clampf(h * 0.225, 34.0, 46.0)
	_badge.position = Vector2(-1, -1)
	_badge.size = Vector2(crystal_w, crystal_h)
	_cost.add_theme_font_size_override("font_size", 19 if tight else 22)
	var cut := _heading.rfind(" ")
	_title.text = _heading.left(cut) + "\n" + _heading.substr(cut + 1) if cut > 0 else _heading
	var left := _badge.position.x + crystal_w + 2
	_fit_label(_title, Rect2(left, 11, maxf(45, w - left - 10), 42), 15, 10)
	_compact.text = _title.text
	if w < 100 and _font.get_multiline_string_size(_compact.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > w - 10:
		_compact.text = _heading.replace(" ", "\n")
	_fit_label(_compact, Rect2(5, 33, w - 10, 46), 14, 9)
	_fit_label(_owner, Rect2(6, 54, w - 12, 14), 11, 9)
	var effects: Array = _extra.get_meta("effects", [])
	if not effects.is_empty():
		# Distribuir efeitos compostos em linhas curtas, sem perder o custo de estresse.
		var sans := _extra.get_theme_font("font")
		var lines: Array[String] = []
		var line := ""
		for effect in effects:
			var candidate := line + " · " + String(effect) if not line.is_empty() else String(effect)
			if not line.is_empty() and sans.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > w - 16:
				lines.append(line)
				line = String(effect)
			else:
				line = candidate
		lines.append(line)
		_extra.text = "\n".join(lines)
		var height := 17 + 12 * (lines.size() - 1)
		var strip_w := minf(w - 10, maxf(62, sans.get_multiline_string_size(_extra.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12))
		_fit_label(_extra, Rect2(mid - strip_w * 0.5, h - 39 - height, strip_w, height), 11, 9)
	var plate_w := minf(w - 8, 74.0 if _number.text.length() > 3 else 49.0)
	_plaque.position = Vector2(mid - plate_w * 0.5, h - 42)
	_plaque.size = Vector2(plate_w, 42)
	_fit_label(_number, Rect2(0, 0, plate_w - 12, 27), 21, 12)
	_number_box.position = _plaque.position + Vector2(6, 6)
	_number_box.size = Vector2(plate_w - 12, 28)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var amount := float(_button.get_meta("hover_amt", 0.0))
	var flying := int(_button.get_meta("hand_idx", -1)) < 0
	var focus := amount > 0.5 and not flying
	if _focus != focus:
		_focus = focus
		_owner.visible = _focus
	if _ink != null:
		var tilt: Vector2 = _button.get_meta("tilt", Vector2.ZERO)
		if flying:
			# Usa a mesma curva do voo, descarte e dissolução que BattleView já controla.
			var grade: ShaderMaterial = _button.get_meta("grade_mat", null)
			if grade != null:
				tilt = grade.get_shader_parameter("tilt")
				amount = float(grade.get_shader_parameter("hover_amt"))
				_ink.set_shader_parameter("dissolve", grade.get_shader_parameter("dissolve_amt"))
				_ink.set_shader_parameter("flare", grade.get_shader_parameter("activation_amt"))
		if not GameState.reduced_motion:
			_phase += delta
			_ink.set_shader_parameter("phase", _phase)
		_ink.set_shader_parameter("pointer", tilt)
		_ink.set_shader_parameter("focus_amount", amount)
		_ink.set_shader_parameter("sweep", 0.0 if GameState.reduced_motion else 1.0 - float(_button.get_meta("sheen_t", 0.0)))
