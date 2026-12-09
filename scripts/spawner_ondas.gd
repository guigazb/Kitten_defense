class_name SpawnerOndas
extends Node

signal fase_vencida
signal progresso_onda_alterado(resolvidos: int, total: int)

@export var arena: ArenaGrid
@export var cenas_gatos: Array[PackedScene] = []
@export var total_gatos_onda: int = 12
@export var intervalo_spawn: float = 4.5

var gatos_spawnados: int = 0
var gatos_finalizados: int = 0
var timer: Timer

func _ready() -> void:
	timer = Timer.new()
	timer.wait_time = intervalo_spawn
	timer.timeout.connect(_spawnar_gato)
	add_child(timer)
	timer.start()
	progresso_onda_alterado.emit(0, total_gatos_onda)

func _spawnar_gato() -> void:
	if gatos_spawnados >= total_gatos_onda or cenas_gatos.is_empty():
		timer.stop()
		return
	
	var linha_sorteada := randi() % arena.linhas
	var cena: PackedScene = cenas_gatos.pick_random()
	var gato: GatoBase = cena.instantiate()
	
	gato.linha = linha_sorteada
	var pos_borda := arena.obter_centro_celula(Vector2i(arena.colunas, linha_sorteada))
	gato.position = pos_borda + Vector2(40, 0)
	gato.gato_saiu_feliz.connect(_on_gato_resolvido)
	gato.gato_chegou_nos_vasos.connect(func(): arena.vaso_alcancado.emit())
	
	arena.add_child(gato)
	gatos_spawnados += 1

func _on_gato_resolvido() -> void:
	gatos_finalizados += 1
	progresso_onda_alterado.emit(gatos_finalizados, total_gatos_onda)
	if gatos_finalizados >= total_gatos_onda:
		fase_vencida.emit()
