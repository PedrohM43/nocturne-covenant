extends RefCounted
## Materiais locais do encontro. Nenhum estado de animação é compartilhado entre heróis.
const LIGHT := preload("res://assets/d1/stage/hero_light.gdshader")
const WATER := preload("res://assets/d1/stage/hero_water.gdshader")
# Centros, raios e inclinações dos olhos em pixels da camada rosto_olhos.
const EYES := {
	"kaelen":[Vector4(67,32,12,6),Vector4(103,44,9,5),Vector2(0.12,0.04),2.80,5.27],
	"rinne":[Vector4(34,39,15,9),Vector4(87,44,12,9),Vector2(0.05,-0.14),1.58,4.45],
	"vex":[Vector4(53,41,15,8),Vector4(116,59,9,8),Vector2(0.23,-0.15),3.78,4.18],
}
var _lit: Dictionary = {}
var _mirrors: Array[Dictionary] = []

func clear() -> void:
	_lit.clear()
	_mirrors.clear()

func light(sp: Sprite2D, cid: String, joint: String, act: int) -> void:
	var face := joint=="rosto_olhos"
	var kind := "face" if face else ("edge" if joint in ["capa_tras","pontas_cabelo","franja","cabelo_traseiro","escudo","espada","adaga_dir","adaga_esq","pose"] else "cloth")
	if not _lit.has(cid):
		_lit[cid]={}
	var palette: Dictionary = _lit[cid]
	if not palette.has(kind):
		var mat := ShaderMaterial.new()
		mat.shader = LIGHT
		mat.set_shader_parameter("edge_gain",0.18 if face else (1.0 if kind=="edge" else 0.38))
		mat.set_shader_parameter("accent",1.0 if cid=="vex" else 0.0)
		if act==2:
			mat.set_shader_parameter("moon",Vector3(1.0,0.38,0.52))
			mat.set_shader_parameter("fire",Vector3(0.90,0.35,0.59))
		if face:
			var eyes: Array = EYES[cid]
			mat.set_shader_parameter("portrait",true)
			mat.set_shader_parameter("eye_a",eyes[0])
			mat.set_shader_parameter("eye_b",eyes[1])
			mat.set_shader_parameter("slant",eyes[2])
		palette[kind]=mat
	sp.material=palette[kind]

func mirror(root: Node2D, sp: Sprite2D, group: Node2D, holder: Node2D, cid: String, side: String, feet: Vector2, act: int, patch: Sprite2D=null) -> void:
	var surface := ShaderMaterial.new()
	surface.shader=WATER
	if act==2:
		surface.set_shader_parameter("water",Vector3(0.99,0.58,0.78))
	var refl := Sprite2D.new()
	refl.name="Water_"+cid+"_"+side
	refl.centered=false
	refl.texture=sp.texture
	refl.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	refl.z_index=4
	refl.material=surface
	root.add_child(refl)
	# A bota em perspectiva tem uma linha de contato própria. A canela
	# acompanha o mesmo plano da bota durante todo o movimento.
	var floor_y := feet.y
	if side.begins_with("bota"):
		var base := Vector2(sp.texture.get_width()*0.5,sp.texture.get_height()-8.0)
		floor_y = root.to_local(sp.to_global(base)).y
		for entry in _mirrors:
			if entry.cid == cid and entry.side == side.replace("bota","perna"):
				entry.floor_y = floor_y
	_mirrors.append({"source":sp,"refl":refl,"surface":surface,"group":group,"holder":holder,
		"cid":cid,"side":side,"floor_y":floor_y,"patch":patch})

func update(root: Node2D, heroes: Dictionary, clock: float, reduced: bool) -> void:
	for key in _lit:
		var actor: Dictionary=heroes[key]
		var pose := String(actor.get("action","idle"))
		var eye: Array=EYES[key]
		var phase := fposmod(clock-float(eye[3]),float(eye[4]))
		var blink := smoothstep(0.0,0.062,phase)*(1.0-smoothstep(0.088,0.186,phase))
		if reduced or pose not in ["idle","focus"]:
			blink=0.0
		if pose=="hit":
			blink=1.0-smoothstep(0.07,0.22,float(actor.time))
		var attention:=float(actor.get("focus_w",0.0))
		var palette: Dictionary = _lit[key]
		for mat in palette.values():
			mat.set_shader_parameter("attention",attention)
		if palette.has("face"):
			palette.face.set_shader_parameter("closure",maxf(blink,0.14*attention))
	var inverse:=root.global_transform.affine_inverse()
	for item in _mirrors:
		var sp: Sprite2D=item.source
		var refl: Sprite2D=item.refl
		var group: Node2D=item.group
		var holder: Node2D=item.holder
		var strength:=holder.modulate.a*group.modulate.a
		var patch: Sprite2D=item.patch
		refl.visible=sp.is_visible_in_tree() and strength>0.01 and sp.texture!=null
		if patch!=null:
			patch.visible=refl.visible
		if not refl.visible:
			continue
		var local := inverse * sp.global_transform
		var floor_y: float=item.floor_y
		var mat: ShaderMaterial=item.surface
		if sp.region_enabled:
			refl.texture=sp.texture
			refl.region_enabled=true
			refl.region_rect=sp.region_rect
			refl.offset=sp.offset
			var page:=sp.texture.get_size()
			var a:=sp.region_rect.position/page
			var b:=sp.region_rect.end/page
			mat.set_shader_parameter("bounds",Vector4(a.x,a.y,b.x,b.y))
		else:
			if patch!=null:
				var dim:=sp.texture.get_size()
				var foot:=local*Vector2(dim.x*0.5,dim.y-8.0)
				var lift:=maxf(0.0,floor_y-foot.y)
				patch.position=Vector2(foot.x,floor_y+0.8)
				patch.modulate.a=0.97*strength*(1.0-smoothstep(2.0,65.0,lift))
		# Refletir a transformação completa preserva a rotação do tornozelo e a escala do pai.
		refl.transform=Transform2D(Vector2.RIGHT,Vector2(0,-0.67),Vector2(0,1.67*floor_y))*local
		refl.modulate.a=strength*(0.52 if sp.region_enabled else 0.63)
		mat.set_shader_parameter("height_map",Vector3(local.x.y,local.y.y,floor_y-local.origin.y))
		mat.set_shader_parameter("seconds",0.0 if reduced else clock)
