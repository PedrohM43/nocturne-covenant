extends "res://scripts/ui/StoryControls.gd"
## Página de leitura dentro do painel do mapa. Nenhum efeito sobre a expedição.
const Text := preload("res://scripts/ui/FirstVisitText.gd")
const Paper := preload("res://scripts/ui/WatchPaper.gd")
const WindowArt := preload("res://scripts/ui/LanternWindow.gd")
const Meeting := preload("res://scripts/ui/CouncilText.gd")
var fade := GradientTexture2D.new()
var witness_col: VBoxContainer
var shoe_col: VBoxContainer
var shore_col: VBoxContainer
var billet: RefCounted
var _pages: Array[VBoxContainer] = []
var _titles: Array[String] = []
var _index := 0
var order_col: VBoxContainer
var light_col: VBoxContainer
var plan_col: VBoxContainer
var name_col: VBoxContainer
var letter: RefCounted
var plan_art: Texture2D
var ink: RefCounted

func _ready() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	fade.width = 512
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color("0a0e19ff"))
	fade.gradient.set_color(1, Color("080d1900"))
	fade.gradient.add_point(0.415, Color("0d101cfb"))
	fade.gradient.add_point(0.52, Color("0c1220ed"))
	fade.gradient.add_point(0.67, Color("11171f00"))
	var title := "Guarda do cais" if GameState.watch_order == "guard" else "Arquivo da Ordem"
	var col := _column()
	order_col = col
	_entry(col, "A primeira ordem", 25, GOLD, true)
	_entry(col, "Lúcia, do forno. Duas pontas queimadas, pela metade.", 23, PAPER)
	_entry(col, title, 18, BLUE, true)
	_entry(col, Text.EVIDENCE[GameState.watch_order], 22, PAPER)
	_entry(col, "A poça do Almirante", 18, BLUE, true)
	_entry(col, "Nina corrigiu a praia no meu mapa. No verso do cartaz, Caio sublinhou “anis” duas vezes.", 22, PAPER)
	_entry(col, "“Se alguém perguntar, você não sabe de poça nenhuma.”", 20, GOLD)
	if not GameState.lantern_stage.is_empty():
		light_col = _column()
		_entry(light_col, "A lanterna de Alden", 25, GOLD, true)
		_entry(light_col, "Bram reconheceu o próprio trabalho na alça de cobre. Esqueceu quem fez a encomenda.", 22, PAPER)
		_entry(light_col, "A marca da Terceira Fenda", 18, BLUE, true)
		_entry(light_col, "Quatro vidros, quatro pessoas à espera de resgate. Na casa junto ao cais moram três.", 22, PAPER)
		if GameState.lantern_stage == "seen":
			_entry(light_col, "Cisterna dos Ecos", 18, BLUE, true)
			var witness := String(Text.TESTIMONY.get(GameState.lantern_reply, "Uma mão esquerda no vidro."))
			_entry(light_col, witness + " A rua continua sob a cidade.", 22, PAPER)
		else:
			_entry(light_col, "Próximo combate", 18, BLUE, true)
			_entry(light_col, "Cada carta acende um vidro. Se você vencer antes da quarta, a própria vitória completa a luz.", 22, PAPER)
		_entry(light_col, "“Hoje.”   — Sera", 20, GOLD)
	if GameState.council_stage == "done" and GameState.watch_plan in GameState.WATCH_PLANS:
		plan_col = _column()
		var id := GameState.watch_plan
		plan_art = load("res://assets/council/seat.png" if id == "escort" else "res://assets/council/window.png")
		ink = preload("res://scripts/ui/VigiaInk.gd").new()
		_entry(plan_col, "Quem fica", 25, GOLD, true)
		_entry(plan_col, Meeting.TITLES[id], 18, BLUE, true)
		_entry(plan_col, Meeting.LOG[id], 22, PAPER)
		_entry(plan_col, "O dominó de Alden", 18, BLUE, true)
		_entry(plan_col, "Quarenta e três a doze. Maren lembra o placar. Quando perguntei quem ganhou, ela precisou se sentar.", 22, PAPER)
		_entry(plan_col, "Na manga de Sera", 18, BLUE, true)
		_entry(plan_col, "Escrevi em azul o nome do caranguejo. Sera pediu uma palavra sem importância.", 22, PAPER)
		if GameState.cistern_stage == "done":
			var echo := preload("res://scripts/ui/CisternText.gd")
			letter = preload("res://scripts/ui/CisternNote.gd").new()
			name_col = _column()
			_entry(name_col, "A Cisterna dos Ecos", 25, GOLD, true)
			_entry(name_col, "O quarto lugar", 18, BLUE, true)
			_entry(name_col, "O pescador da escada se chama Bento. Bateu duas vezes por baixo da mesa, com a esquerda.", 22, PAPER)
			_entry(name_col, "O pedido de Bento", 18, BLUE, true)
			_entry(name_col, echo.NOTE, 23, GOLD)
			_entry(name_col, "No vidro", 18, BLUE, true)
			var clue := String(echo.HINTS.get(GameState.lantern_reply, "Vi a cozinha de outro ângulo."))
			_entry(name_col, clue + " Ainda não sei onde ele está.", 22, PAPER)
			if GameState.witness_stage == "done":
				var proof := preload("res://scripts/ui/WitnessText.gd")
				billet = preload("res://scripts/ui/WitnessInk.gd").new()
				witness_col = _column()
				_entry(witness_col,"A testemunha",25,GOLD,true)
				_entry(witness_col,"Quarenta e três a doze",18,BLUE,true)
				_entry(witness_col,proof.LOG,22,PAPER)
				_entry(witness_col,"O recibo da Ordem",18,BLUE,true)
				_entry(witness_col,proof.COST,22,PAPER)
				_entry(witness_col,"Na manga de Sera",18,BLUE,true)
				_entry(witness_col,proof.BLUE,22,PAPER)
	# Da pista mais recente até a primeira ordem. O botão antecipa a página seguinte.
	if witness_col != null and GameState.tide_stage in ["trail","done"]:
		var tide := preload("res://scripts/ui/TideText.gd")
		shoe_col = _column()
		_entry(shoe_col,"O sapato esquerdo",25,GOLD,true)
		_entry(shoe_col,"O laço",18,BLUE,true)
		_entry(shoe_col,tide.MAP_LOG,22,PAPER)
		_entry(shoe_col,"Na taverna",18,BLUE,true)
		_entry(shoe_col,tide.REPLY_LOG.get(GameState.tide_reply,"Lívia repetiu o nome de Nina."),22,PAPER)
		_entry(shoe_col,"O Grande Sino",18,BLUE,true)
		_entry(shoe_col,tide.TOLL_LOG,22,PAPER)
		if GameState.tide_stage == "done":
			shore_col = _column()
			_entry(shore_col,"O Almirante",25,GOLD,true)
			_entry(shore_col,"Na voz de Nina",18,BLUE,true)
			_entry(shore_col,"“Mãe. Isso é um balde.”",26,GOLD)
			_entry(shore_col,"Depois do sino",18,BLUE,true)
			_entry(shore_col,tide.SHORE_LOG,22,PAPER)
			_entry(shore_col,"A promessa",18,BLUE,true)
			_entry(shore_col,"Ela nos ouviu. Preciso descobrir como trazer Nina de volta.",22,PAPER)
	_add_page(shore_col,"O Almirante")
	_add_page(shoe_col,"O sapato esquerdo")
	_add_page(witness_col,"A testemunha")
	_add_page(name_col,"Cisterna dos Ecos")
	_add_page(plan_col,"Quem fica")
	_add_page(light_col,"Lanterna de Alden")
	_add_page(order_col,"Primeira ordem")
	resized.connect(queue_redraw)

func _column() -> VBoxContainer:
	var col := VBoxContainer.new()
	add_child(col)
	col.anchor_right = 0.53
	col.offset_left = 29
	col.offset_top = 24
	col.add_theme_constant_override("separation", 11)
	return col

func _add_page(col: VBoxContainer, title: String) -> void:
	if col != null:
		col.visible = _pages.is_empty()
		_pages.append(col)
		_titles.append(title)

func next_title() -> String:
	return _titles[(_index+1) % _titles.size()]

func next_page() -> String:
	_pages[_index].hide()
	_index = (_index+1) % _pages.size()
	_pages[_index].show()
	queue_redraw()
	return next_title()

func _entry(holder: Control, words: String, px: int, tint: Color, title := false) -> void:
	var l := _label(Rect2(), px, tint, title, holder)
	l.text = words
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var map_size := Vector2(size.y * 1.78, size.y)
	var center := Vector2(size.x * 0.754, size.y * 0.50)
	draw_rect(area, Color("0c101b"))
	if shore_col != null and shore_col.visible:
		draw_texture_rect(preload("res://assets/mare/relief.png"),Rect2(center - map_size*Vector2(0.40,0.50),map_size),false)
		var stamp := minf(size.x/1380,0.62)
		var point := center + Vector2(0, size.y*0.291)
		Paper._sheet(self,Rect2(point-Vector2(155,173)*stamp,Vector2(310,269)*stamp),4)
		preload("res://scripts/ui/TideDrawing.gd").portrait(self,point,stamp,3.0)
	elif shoe_col != null and shoe_col.visible:
		draw_texture_rect(preload("res://assets/mare/knot.png"),Rect2(center - map_size*Vector2(0.51,0.50),map_size),false)
	elif witness_col != null and witness_col.visible:
		draw_texture_rect(preload("res://assets/witness/blue.png"),Rect2(center - map_size*Vector2(0.54,0.44),map_size),false)
		billet.note(self,center+Vector2(0,size.y*0.274),minf(size.x/1510,0.57),1.0)
	elif name_col != null and name_col.visible:
		draw_texture_rect(preload("res://assets/cistern/face.png"), Rect2(center - map_size * Vector2(0.61, 0.49), map_size), false)
		letter.draw(self, center + Vector2(0, size.y * 0.298), minf(size.x / 1580, 0.57), 1.0, false)
	elif plan_col != null and plan_col.visible:
		var focus := 0.43 if GameState.watch_plan == "escort" else 0.69
		draw_texture_rect(plan_art, Rect2(center - map_size * Vector2(focus, 0.49), map_size), false)
		ink.sheet(self, center + Vector2(0, size.y * 0.286), minf(size.x / 1450, 0.61), 1, false)
	elif light_col != null and light_col.visible:
		if GameState.lantern_stage == "seen":
			draw_texture_rect(WindowArt.GLASS, Rect2(center - map_size * 0.5, map_size), false)
		else:
			draw_texture_rect(preload("res://assets/forja/bram.png"), Rect2(center - map_size * Vector2(0.63, 0.5), map_size), false)
			var width := minf(105, size.x * 0.14)
			WindowArt.draw_mark(self, Rect2(center + Vector2(-width * 0.5, size.y * 0.155), Vector2(width, width * 0.945)), 4, true)
	else:
		draw_texture_rect(Paper.CHART, Rect2(center - map_size * 0.5, map_size), false)
		Paper.draw_pool(self, center, minf(size.y / 720.0, size.x / 1150.0), 1)
	draw_texture_rect(fade, area, false)
	draw_rect(area.grow(-6), Color(GOLD, 0.64), false, 1, true)
