class_name PlantaBase
extends Area2D

signal planta_recolhida(celula: Vector2i)

enum Tipo { PRODUTORA, BLOQUEADORA, BORRIFADORA }

@export var tipo: Tipo = Tipo.BORRIFADORA
@export var paciencia_max: float = 100.0
@export var intervalo_acao: float = 2.0
@export var cena_projetil: PackedScene
@export var energia_gerada: float = 1.5

var linha: int = 0
var celula_grid: Vector2i
var paciencia_atual: float
var gerenciador_deck: GerenciadorDeck

@onready var timer_acao: Timer = $TimerAcao

func _ready() -> void:
	add_to_group("plantas")
	paciencia_atual = paciencia_max
	timer_acao.wait_time = intervalo_acao
	timer_acao.timeout.connect(_executar_acao)
	timer_acao.start()

func _executar_acao() -> void:
	match tipo:
		Tipo.PRODUTORA:
			if gerenciador_deck:
				gerenciador_deck.adicionar_energia(energia_gerada)
		Tipo.BORRIFADORA:
			if _tem_gato_na_faixa() and cena_projetil:
				var proj := cena_projetil.instantiate()
				proj.global_position = global_position + Vector2(24, 0)
				get_parent().add_child(proj)

func _tem_gato_na_faixa() -> bool:
	for gato in get_tree().get_nodes_in_group("gatos"):
		if not gato.satisfeito and gato.linha == linha and gato.global_position.x > global_position.x:
			return true
	return false

func receber_mordiscada(valor: float) -> void:
	paciencia_atual -= valor
	if paciencia_atual <= 0.0:
		planta_recolhida.emit(celula_grid)
		queue_free()
