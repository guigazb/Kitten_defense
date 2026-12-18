class_name SpawnerOndas
extends Node

signal fase_vencida
signal progresso_onda_alterado(resolvidos: int, total: int)
signal horda_iniciada
signal horda_terminada

@export var arena: ArenaGrid
@export var cenas_gatos: Array[PackedScene] = []
@export var total_gatos_onda: int = 12
@export var intervalo_spawn: float = 4.5
# Grandes ninhadas (Horda de Miados do GDD): trechos da onda em que os gatos chegam bem mais depressa.
## Onde cada ninhada começa, como fração dos gatos da onda (0.7 = depois de 70% dos gatos). A última vai até o fim.
@export var ninhadas: PackedFloat32Array = [0.7]
## Quantos gatos vêm em cada ninhada que não é a última.
@export var gatos_por_ninhada: int = 6
@export var intervalo_horda: float = 1.6
# Gatos mais "teimosos" nas fases avançadas: multiplica o medidor de distração.
@export var multiplicador_distracao: float = 1.0
# Os primeiros gatos chegam devagar e a velocidade sobe até a normal ao longo da onda.
@export_range(0.1, 1.0) var velocidade_inicial: float = 0.6
@export_range(0.1, 1.0) var fracao_aceleracao: float = 0.6

var gatos_spawnados: int = 0
var gatos_finalizados: int = 0
var ninhada_atual: int = -1  # índice da última ninhada que começou
var fim_ninhada: int = -1     # gatos_spawnados em que a ninhada atual acaba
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
	gato.distracao_max *= multiplicador_distracao
	var progresso := clampf(gatos_spawnados / (total_gatos_onda * fracao_aceleracao), 0.0, 1.0)
	gato.velocidade *= lerpf(velocidade_inicial, 1.0, progresso)
	var pos_borda := arena.obter_centro_celula(Vector2i(arena.colunas, linha_sorteada))
	gato.position = pos_borda + Vector2(40, 0)
	gato.gato_satisfeito.connect(_on_gato_resolvido)
	gato.gato_chegou_nos_vasos.connect(func(): arena.vaso_alcancado.emit())
	
	arena.add_child(gato)
	gatos_spawnados += 1
	if gatos_spawnados == fim_ninhada:
		timer.wait_time = intervalo_spawn
		horda_terminada.emit()
	var proxima := ninhada_atual + 1
	if proxima < ninhadas.size() and gatos_spawnados == inicio_ninhada(proxima):
		ninhada_atual = proxima
		var ultima := proxima == ninhadas.size() - 1
		fim_ninhada = -1 if ultima else gatos_spawnados + gatos_por_ninhada
		timer.wait_time = intervalo_horda
		horda_iniciada.emit()

func inicio_ninhada(indice: int) -> int:
	return roundi(total_gatos_onda * ninhadas[indice])

func eh_ultima_ninhada() -> bool:
	return ninhada_atual == ninhadas.size() - 1

func _on_gato_resolvido() -> void:
	gatos_finalizados += 1
	progresso_onda_alterado.emit(gatos_finalizados, total_gatos_onda)
	if gatos_finalizados >= total_gatos_onda:
		fase_vencida.emit()
