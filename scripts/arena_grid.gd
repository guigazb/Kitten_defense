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

func _draw() -> void:
	if not mostrar_grade:
		return
	for l in range(linhas):
		for c in range(colunas):
			var rect := Rect2(Vector2(c, l) * tamanho_celula, tamanho_celula)
			var cor := Color(0.2, 0.5, 0.2, 0.25) if (l + c) % 2 == 0 else Color(0.15, 0.4, 0.15, 0.25)
			draw_rect(rect, cor, true)
			draw_rect(rect, Color(1, 1, 1, 0.15), false, 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		definir_modo_regador(not modo_regador)
	elif event is InputEventMouseButton and event.pressed:
		var pos_local := get_local_mouse_position()
		var celula := Vector2i(floori(pos_local.x / tamanho_celula.x), floori(pos_local.y / tamanho_celula.y))
		if event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and modo_regador):
			_tentar_recolher(celula)
			definir_modo_regador(false)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_tentar_plantar(celula)

# Regador (tecla R ou botão na HUD): o próximo clique recolhe uma planta.
func definir_modo_regador(ativo: bool) -> void:
	modo_regador = ativo
	modo_regador_alterado.emit(ativo)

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

func obter_centro_celula(celula: Vector2i) -> Vector2:
	return Vector2(celula) * tamanho_celula + (tamanho_celula * 0.5)

# Toda planta que sai do grid (recolhida, comida ou caixa usada) passa por aqui.
func _on_planta_recolhida(celula: Vector2i) -> void:
	celulas_ocupadas.erase(celula)
	$SomCavar.play()
