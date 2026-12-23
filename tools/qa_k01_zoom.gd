extends "res://tools/qa_k01.gd"
## Prova de detalhe. Não altera a câmera da campanha ou a hierarquia dos atores.
var reference: Node2D
var sources: Array[Node] = []
var copies: Array[Node2D] = []

func _fixture(second: bool) -> bool:
	if not await super._fixture(second):
		return false
	var overlay := CanvasLayer.new()
	overlay.layer = 220
	add_child(overlay)
	var plane := TextureRect.new()
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([Color("444858"),Color("1a1b26")])
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.46,0.46)
	tex.fill_to = Vector2(0.95,1.11)
	plane.texture = tex
	overlay.add_child(plane)
	plane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var zoom := Node2D.new()
	zoom.position = Vector2(399,220)
	zoom.scale = Vector2.ONE*0.307
	overlay.add_child(zoom)
	reference = stage._heroes.kaelen.rig
	sources = reference.find_children("*","Node2D",true,false).filter(func(item): return item is Sprite2D or item is Polygon2D)
	for src in sources:
		var copy := src.duplicate(0) as Node2D
		zoom.add_child(copy)
		copies.append(copy)
	RenderingServer.frame_pre_draw.connect(_copy_pose)
	return true

func _copy_pose() -> void:
	if not is_instance_valid(reference): return
	var inv := reference.global_transform.affine_inverse()
	for i in sources.size():
		var source: Node2D = sources[i]
		var part := copies[i]
		part.visible = source.is_visible_in_tree()
		part.transform = inv*source.global_transform
		part.z_index = source.z_index
		part.modulate = source.modulate
		part.self_modulate = source.self_modulate
		if source is Polygon2D and part is Polygon2D:
			part.polygon = source.polygon
			continue
		if source is Sprite2D and part is Sprite2D:
			part.texture = source.texture

func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_copy_pose):
		RenderingServer.frame_pre_draw.disconnect(_copy_pose)
