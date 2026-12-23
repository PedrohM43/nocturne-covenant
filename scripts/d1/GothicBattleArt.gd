extends RefCounted
## Peças de apresentação. Os valores vêm de BattleView, que continua responsável
## pelos turnos, pelas cartas, pelos alvos e pelas habilidades.

const ORB := preload("res://assets/d1/hud/medalhao_pa.png")
const END := preload("res://assets/d1/hud/botao_fim_turno_normal.png")
const LIT := preload("res://assets/d1/hud/botao_fim_turno_hover.png")
const DOWN := preload("res://assets/d1/hud/botao_fim_turno_pressionado.png")
const ENEMY := preload("res://assets/d1/hud/moldura_inimigo.png")
const RED := preload("res://assets/d1/hud/barra_inimigo_preenchimento.png")
const TITLE := preload("res://assets/fonts/cinzel.ttf")
const BODY := preload("res://assets/fonts/ebgaramond.ttf")
const GOLD := Color("#e8c58c")
const LINE := Color("#9a7547")
const CREAM := Color("#fff3d9")
const GLOW := Color("#eec3ff")
const INK := Color(0.022,0.014,0.028,0.94)


static func lettering(node: Control, font: Font, s: String, at: Vector2, w: float, px: int, col: Color = CREAM) -> void:
	if s.is_empty():
		return
	var length := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if length > w:
		px = maxi(10, floori(px * w / length))
	var baseline := Vector2(at.x - w * 0.5, at.y + (font.get_ascent(px) - font.get_descent(px)) * 0.5).round()
	node.draw_string_outline(font, baseline + Vector2(0, 1), s, HORIZONTAL_ALIGNMENT_CENTER, w, px, 3, INK)
	node.draw_string(font, baseline, s, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)


static func diamond(node: Control, p: Vector2, r: float, col: Color) -> void:
	node.draw_colored_polygon(PackedVector2Array([p+Vector2(-r,0),p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r)]),col)


static func plaque(n: Control, rect: Rect2, edge: Color, fill: Color, notch: float = 8.0) -> void:
	var a := rect.position
	var b := rect.end
	var m := rect.get_center().y
	var pts := PackedVector2Array([Vector2(a.x,m),Vector2(a.x+notch,a.y),Vector2(b.x-notch,a.y),Vector2(b.x,m),Vector2(b.x-notch,b.y),Vector2(a.x+notch,b.y),Vector2(a.x,m)])
	n.draw_colored_polygon(pts, fill)
	n.draw_polyline(pts, edge, 1.0, true)


static func fringe(n: Control, center: Vector2, width: float, col: Color) -> void:
	for d in [-1,1]:
		n.draw_line(center+Vector2(d*5,0),center+Vector2(d*width,0),col,1.0,true)
		diamond(n,center+Vector2(d*width,0),2.1,col)
	diamond(n,center,4.0,col)
	diamond(n,center,2.2,INK)


static func tray(n: Control) -> void:
	var w := n.size.x
	var h := n.size.y
	if h < 1.0 or w < 1.0:
		return
	var a := Color(0.050,0.062,0.086,0.78)
	var b := Color(0.025,0.023,0.037,0.85)
	n.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(0,h)]),PackedColorArray([a,a,b,b]))
	for sy in [1,-1]:
		var y := 1.0 if sy == 1 else h-2.0
		n.draw_line(Vector2(0,y),Vector2(w,y),LINE,1.4,true)
		n.draw_line(Vector2(0,y+3*sy),Vector2(w,y+3*sy),Color("#715537"),0.7,true)
		for sx in [1,-1]:
			var origin := Vector2(1 if sx==1 else w-1,y)
			var d := Vector2(sx,sy)
			for offset in [0,6]:
				var corner := PackedVector2Array()
				for p in [Vector2(0,64),Vector2(7,39),Vector2(18,25),Vector2(20,12),Vector2(34,12),Vector2(43,6),Vector2(72,0)]:
					corner.append(origin + (p+Vector2.ONE*offset)*d)
				n.draw_polyline(corner, Color("#b4915d") if offset==0 else Color("#705835"),1,true)
			diamond(n,origin+Vector2(20,12)*d,4.4,GOLD)
			diamond(n,origin+Vector2(20,12)*d,2.4,INK)
			diamond(n,origin+Vector2(74,0)*d,3.7,GOLD)
			diamond(n,origin+Vector2(201,0)*d,4.0,GOLD)
		diamond(n,Vector2(w/2,y),5,GOLD)
		diamond(n,Vector2(w/2,y),3,INK)


static func orb(panel: Control) -> void:
	var x := panel.size.x * 0.5
	var y := panel.size.y * 0.5
	panel.draw_texture_rect(ORB,Rect2(x-84,y-73,168,146),false)
	lettering(panel,TITLE,"PA",Vector2(x,y+21),68,18,GOLD)


static func clear_button(btn: Button) -> void:
	for key in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		btn.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(btn.queue_redraw)
	btn.mouse_exited.connect(btn.queue_redraw)
	btn.focus_entered.connect(btn.queue_redraw)
	btn.focus_exited.connect(btn.queue_redraw)
	btn.resized.connect(btn.queue_redraw)


static func end_turn(btn: Button) -> void:
	var lit := btn.is_hovered() or btn.has_focus()
	var tex := DOWN if btn.button_pressed else (LIT if lit else END)
	var box := Rect2(Vector2(0,2 if btn.button_pressed else 0),btn.size)
	var pos := box.get_center()
	btn.draw_texture_rect_region(tex,box,Rect2(Vector2(6,6),tex.get_size()-Vector2(12,12)))
	var col := Color.WHITE if lit else CREAM
	lettering(btn,TITLE,"ENCERRAR",pos-Vector2(0,11),btn.size.x*0.68,19,col)
	lettering(btn,TITLE,"TURNO",pos+Vector2(0,11),btn.size.x*0.68,19,col)


static func hero(btn: Button, key: String, accent: Color, cost: int, pips: int, stress: int, echoes: int) -> void:
	var active := not btn.disabled
	var hover := btn.is_hovered() or btn.has_focus()
	var edge := (accent.lightened(0.45) if active else (GOLD if hover else Color("#b19159")))
	if echoes >= 0:
		edge = Color("#ff7689")
	var w := btn.size.x
	var bg := Color(0.025,0.016,0.027,0.81)
	if active:
		bg = bg.lerp(Color(accent,0.96),0.36 if hover else 0.24)
	plaque(btn,Rect2(1,2,w-2,29),edge,bg)
	diamond(btn,Vector2(21,16.5),10.5,edge)
	diamond(btn,Vector2(21,16.5),9.0,Color("#282033") if active else INK)
	lettering(btn,BODY,key,Vector2(21,16),16,13)
	lettering(btn,BODY,str(cost)+" EP" if echoes < 0 else "ECO "+str(echoes),Vector2(w-25,16),40,14,edge if echoes >= 0 else GOLD)
	for i in range(4):
		var p := Vector2(w*0.5+(i-1.5)*10,30)
		diamond(btn,p,4,edge)
		diamond(btn,p,2.9,accent.lightened(0.36) if i<pips else INK)
	if active:
		diamond(btn,Vector2(w-3,16),4.2,Color.WHITE)
	if stress>0 or hover or echoes >= 0:
		var col := Color("#ff8094") if stress>=80 else CREAM
		btn.draw_rect(Rect2(15,37,w-30,4),INK)
		btn.draw_rect(Rect2(16,38,(w-32)*clampf(stress/100.0,0,1),2),Color("#de445d"))
		lettering(btn,BODY,"Colapso" if echoes>=0 else "Estresse "+str(stress),Vector2(w*0.5,47),w-18,12,col)


static func enemy(btn: Button) -> void:
	var data: Dictionary = btn.get_meta("d6_enemy",{})
	if data.is_empty():
		return
	var w := btn.size.x
	var h := btn.size.y
	var x := w * 0.5
	var focused := bool(data.focus)
	var edge := GOLD if focused or btn.is_hovered() else LINE
	var title_y := h - 60.0
	var name := String(data.name)
	var wide := w>340
	var hp := int(data.hp)
	if hp<=0:
		lettering(btn,TITLE,"Derrotado",Vector2(x,h-37),w-30,15)
		return
	var bw := minf(w - 2,365)
	var tw := bw-22
	var r := Rect2(x-bw*0.5,h-50,bw,36 if wide else 32)
	var font_size := 23 if wide else 19
	var marker := focused and bool(data.multiple)
	plaque(btn,Rect2(x-tw*0.5,title_y-14,tw,27),Color(edge,0.32),Color(0.013,0.012,0.025,0.70),16)
	lettering(btn,BODY,name,Vector2(x,title_y-2),tw-40,font_size,CREAM if focused else Color("#eddfcf"))
	if marker:
		for side in [-1,1]:
			diamond(btn,Vector2(x+side*(tw*0.5-14),title_y-1),5,Color("#fff0ad"))
	btn.draw_texture_rect_region(ENEMY,r,Rect2(Vector2(6,6),ENEMY.get_size()-Vector2(12,12)),Color.WHITE if focused else Color(0.82,0.8,0.8))
	var f := clampf(float(data.ratio),0.0,1.0)
	if f>0.0:
		btn.draw_texture_rect_region(RED,Rect2(r.position+r.size*Vector2(0.089,0.373),r.size*Vector2(0.758*f,0.276)),Rect2(Vector2.ZERO,RED.get_size()*Vector2(f,1)))
	lettering(btn,BODY,str(hp),Vector2(r.position.x+r.size.x*0.911,r.get_center().y),bw*0.1,20)
	var ten := int(data.ten)
	var cap := int(data.cap)
	for i in range(cap):
		var p := Vector2(x+(i-(cap-1)*0.5)*10,h-15)
		diamond(btn,p,4.25,edge)
		diamond(btn,p,2.8,Color("#ffdc88") if i<ten else INK)
	var status := String(data.status)
	if not status.is_empty():
		var sw := minf(bw-14, maxf(76, BODY.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+20))
		plaque(btn,Rect2(x-sw*0.5,h-98,sw,20),LINE,INK)
		lettering(btn,BODY,status,Vector2(x,h-89),sw-15,15,GLOW)
