extends "res://scripts/ui/StoryControls.gd"
## Uma lembrança no fim da primeira expedição. Só lê os totais capturados pelo RunScene.
const Seal := preload("res://scripts/ui/SummarySeal.gd")
const DAWN := preload("res://assets/mare/relief.png")
const BOX := Rect2(0,0,1064,552)
const FACE := Rect2(548,0,516,552)
var edge := GradientTexture2D.new()
var base := GradientTexture2D.new()

func _ready() -> void:
	custom_minimum_size = BOX.size
	clip_contents = true
	edge.width = 256
	edge.gradient = Gradient.new()
	edge.gradient.set_color(0,Color("080e1c"))
	edge.gradient.set_color(1,Color("080e1c00"))
	base.fill_to = Vector2(0,1)
	base.height = 256
	base.gradient = Gradient.new()
	base.gradient.set_color(0,Color("060c1900"))
	base.gradient.set_color(1,Color("060c19ff"))
	base.gradient.add_point(0.52,Color("060c19de"))

func display(floors: int,kills: int,ash: int,gifts: Array,cycle: int) -> Button:
	var seal := Seal.new()
	seal.position = Vector2(43,40)
	seal.size = Vector2(81,81)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(seal)
	_label(Rect2(146,40,414,30),18,GOLD,true).text = "Vitória     ·     Ato I"
	_label(Rect2(144,72,481,56),37,PAPER,true).text = "De volta a Véspera"
	_label(Rect2(49,145,568,35),23,PAPER).text = "%d salas superadas      ·      %d inimigos vencidos" % [floors,kills]
	_label(Rect2(49,212,533,39),23,BLUE,true).text = "+%d Cinzas de Memória" % ash
	_label(Rect2(49,264,533,36),20,GOLD,true).text = "Presentes da expedição    ·    %d" % gifts.size()
	var counts := {}
	for id in gifts:
		counts[id] = int(counts.get(id,0))+1
	var items: Array[String] = []
	for id in counts:
		var title := String(TownDB.get_gift(id).get("name",id))
		items.append(title+(" ×%d"%counts[id] if counts[id]>1 else ""))
	var cargo := _label(Rect2(49,301,513,116),19,PAPER)
	cargo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cargo.text = "Nenhum" if items.is_empty() else "   ·   ".join(items)
	for px in [19,18,17,16]:
		cargo.add_theme_font_size_override("font_size",px)
		if cargo.get_line_count()*cargo.get_line_height()<=108:
			break
	_label(Rect2(49,425,553,34),20,PAPER).text = "Ciclo %d     ·     Esperança do Farol   %d/100" % [cycle,GameState.beacon_hope]
	_label(Rect2(650,395,391,40),18,GOLD,true).text = "No quarto do Vigia"
	_label(Rect2(650,436,400,89),23,PAPER).text = "Guardei o desenho de Lívia\nna página da poça."
	var button := Button.new()
	button.name = "GoHome"
	button.text = "Retornar à Cidade-Farol"
	ThemeUI.role_button(button,true)
	button.add_theme_font_override("font",ThemeUI.title_font())
	button.add_theme_font_size_override("font_size",20)
	button.position = Vector2(49,467)
	button.size = Vector2(499,51)
	add_child(button)
	return button

func _draw() -> void:
	draw_rect(BOX,Color("080e1c"))
	var span := DAWN.get_size()
	var crop := FACE.size*span.y/FACE.size.y
	draw_texture_rect_region(DAWN,FACE,Rect2(Vector2(span.x*0.395-crop.x*0.5,0),crop))
	draw_texture_rect(edge,Rect2(548,0,145,552),false)
	draw_texture_rect(base,Rect2(548,284,516,268),false)
	draw_rect(BOX.grow(-2),Color(GOLD,0.8),false,1.6,true)
	draw_rect(BOX.grow(-9),Color(GOLD,0.22),false,1.2,true)
	draw_line(Vector2(49,194),Vector2(542,194),Color(GOLD,0.56),1.4,true)
	draw_line(Vector2(49,411),Vector2(542,411),Color(GOLD,0.52),1.4,true)
	draw_line(Vector2(650,432),Vector2(930,432),Color(GOLD,0.57),1.3,true)
