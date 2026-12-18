class_name ArenaGrid
extends Node2D

signal vaso_alcancado
signal modo_regador_alterado(ativo: bool)

@export var gerenciador_deck: GerenciadorDeck
@export var linhas: int = 5
@export var colunas: int = 9
@export var tamanho_celula: Vector2 = Vector2(96, 96)
@export var mostrar_grade: bool = true  # desligue quando o fundo já tem a grade desenhada

var celulas_ocupadas: Dictionary = {}
var modo_regador: bool = false
var celula_mouse := Vector2i(-1, -1)

func _ready() -> void:
	gerenciador_deck.selecao_alterada.connect(func(_i): queue_redraw())

# Só redesenha quando o mouse muda de casa.
func _process(_delta: float) -> void:
	var celula := _celula_do_mouse()
	if celula != celula_mouse:
		celula_mouse = celula
		queue_redraw()

func _celula_do_mouse() -> Vector2i:
	var pos := get_local_mouse_position()
	var celula := Vector2i(floori(pos.x / tamanho_celula.x), floori(pos.y / tamanho_celula.y))
	return celula if _dentro(celula) else Vector2i(-1, -1)

func _dentro(celula: Vector2i) -> bool:
	return celula.x >= 0 and celula.x < colunas and celula.y >= 0 and celula.y < linhas

func _draw() -> void:
	if mostrar_grade:
		for l in range(linhas):
			for c in range(colunas):
				var rect := Rect2(Vector2(c, l) * tamanho_celula, tamanho_celula)
				var cor := Color(0.2, 0.5, 0.2, 0.25) if (l + c) % 2 == 0 else Color(0.15, 0.4, 0.15, 0.25)
				draw_rect(rect, cor, true)
				draw_rect(rect, Color(1, 1, 1, 0.15), false, 1.0)
	_desenhar_destaque()

# Destaca a casa sob o mouse e mostra a prévia da planta selecionada.
func _desenhar_destaque() -> void:
	if not _dentro(celula_mouse):
		return
	var rect := Rect2(Vector2(celula_mouse) * tamanho_celula, tamanho_celula).grow(-4)
	var ocupada := celulas_ocupadas.has(celula_mouse)
	if modo_regador:
		if ocupada:
			draw_rect(rect, Color(0.55, 0.8, 1, 0.35))
			draw_rect(rect, Color(1, 1, 1, 0.9), false, 3.0)
		return
	var indice := gerenciador_deck.indice_selecionado
	if indice == -1:
		return
	var carta := gerenciador_deck.mao_atual[indice]
	var pode := not ocupada and gerenciador_deck.energia_atual >= carta.custo
	draw_rect(rect, Color(1, 1, 1, 0.3) if pode else Color(1, 0.35, 0.35, 0.3))
	draw_rect(rect, Color(1, 1, 1, 0.9) if pode else Color(1, 0.5, 0.5, 0.9), false, 3.0)
	if not ocupada and carta.icone:
		var tam := carta.icone.get_size()
		var esc := minf((rect.size.x - 8) / tam.x, (rect.size.y - 8) / tam.y)
		draw_texture_rect(carta.icone, Rect2(rect.get_center() - tam * esc * 0.5, tam * esc), false, Color(1, 1, 1, 0.55))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		definir_modo_regador(not modo_regador)
	elif event is InputEventMouseButton and event.pressed:
		var celula := _celula_do_mouse()
		if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and modo_regador):
			_tentar_recolher(celula)
			definir_modo_regador(false)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_tentar_plantar(celula)

# Regador (tecla R ou botão na HUD): o próximo clique recolhe uma planta.
func definir_modo_regador(ativo: bool) -> void:
	modo_regador = ativo
	modo_regador_alterado.emit(ativo)
	queue_redraw()

func _tentar_plantar(celula: Vector2i) -> void:
	if not _dentro(celula) or celulas_ocupadas.has(celula):
		return
	
	var carta := gerenciador_deck.tentar_jogar_carta_selecionada()
	if carta == null or carta.cena_planta == null:
		return
	
	var nova_planta: PlantaBase = carta.cena_planta.instantiate()
	nova_planta.position = obter_centro_celula(celula)
	nova_planta.linha = celula.y
	nova_planta.celula_grid = celula
	nova_planta.custo_pago = carta.custo
	nova_planta.gerenciador_deck = gerenciador_deck
	nova_planta.planta_recolhida.connect(_on_planta_recolhida)
	
	add_child(nova_planta)
	celulas_ocupadas[celula] = nova_planta
	$SomPlantar.play()

func _tentar_recolher(celula: Vector2i) -> void:
	if not celulas_ocupadas.has(celula):
		return
	var planta: PlantaBase = celulas_ocupadas[celula]
	if is_instance_valid(planta):
		gerenciador_deck.adicionar_energia(planta.custo_pago * 0.5)
		planta.remover_planta()

func obter_centro_celula(celula: Vector2i) -> Vector2:
	return Vector2(celula) * tamanho_celula + (tamanho_celula * 0.5)

# Toda planta que sai do grid (recolhida, comida ou caixa usada) passa por aqui.
func _on_planta_recolhida(celula: Vector2i) -> void:
	celulas_ocupadas.erase(celula)
	$SomCavar.play()
	queue_redraw()
