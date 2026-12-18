class_name ArenaGrid
extends Node2D

signal vaso_alcancado

@export var gerenciador_deck: GerenciadorDeck
@export var linhas: int = 5
@export var colunas: int = 9
@export var tamanho_celula: Vector2 = Vector2(96, 96)

var celulas_ocupadas: Dictionary = {}

func _draw() -> void:
	for l in range(linhas):
		for c in range(colunas):
			var rect := Rect2(Vector2(c, l) * tamanho_celula, tamanho_celula)
			var cor := Color(0.2, 0.5, 0.2, 0.25) if (l + c) % 2 == 0 else Color(0.15, 0.4, 0.15, 0.25)
			draw_rect(rect, cor, true)
			draw_rect(rect, Color(1, 1, 1, 0.15), false, 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var pos_local := get_local_mouse_position()
		var celula := Vector2i(floori(pos_local.x / tamanho_celula.x), floori(pos_local.y / tamanho_celula.y))
		if event.button_index == MOUSE_BUTTON_LEFT:
			_tentar_plantar(celula)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_tentar_recolher(celula)

func _tentar_plantar(celula: Vector2i) -> void:
	if celula.x < 0 or celula.x >= colunas or celula.y < 0 or celula.y >= linhas:
		return
	if celulas_ocupadas.has(celula):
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
		$SomCavar.play()

func obter_centro_celula(celula: Vector2i) -> Vector2:
	return Vector2(celula) * tamanho_celula + (tamanho_celula * 0.5)

func _on_planta_recolhida(celula: Vector2i) -> void:
	celulas_ocupadas.erase(celula)
