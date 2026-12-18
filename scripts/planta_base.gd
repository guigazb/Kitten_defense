class_name PlantaBase
extends Area2D

signal planta_recolhida(celula: Vector2i)

enum Tipo { PRODUTORA, BLOQUEADORA, BORRIFADORA, CAIXA }

@export var tipo: Tipo = Tipo.BORRIFADORA
@export var paciencia_max: float = 100.0
@export var intervalo_acao: float = 2.0
@export var cena_projetil: PackedScene
@export var energia_gerada: float = 1.5
## Produtoras: Girassol rende de dia, Flor da Lua rende à noite. Fora do seu horário rendem só esta fração.
@export var rende_a_noite: bool = false
@export_range(0.0, 1.0) var fracao_fora_de_hora: float = 0.35
@export var tempo_distracao_caixa: float = 5.0

var linha: int = 0
var celula_grid: Vector2i
var custo_pago: float = 0.0
var paciencia_atual: float
var gerenciador_deck: GerenciadorDeck
var caixa_ocupada: bool = false

const CENA_MOEDA := preload("res://cenas/plantas/moeda_energia.tscn")

@onready var timer_acao: Timer = $TimerAcao

func _ready() -> void:
	add_to_group("plantas")
	paciencia_atual = paciencia_max
	if tipo == Tipo.PRODUTORA or tipo == Tipo.BORRIFADORA:
		timer_acao.wait_time = intervalo_acao
		timer_acao.timeout.connect(_executar_acao)
		timer_acao.start()

func _executar_acao() -> void:
	match tipo:
		Tipo.PRODUTORA:
			# A energia sai como moedinha para o jogador clicar.
			var moeda: MoedaEnergia = CENA_MOEDA.instantiate()
			var fora_de_hora := gerenciador_deck != null and gerenciador_deck.fase_noturna != rende_a_noite
			moeda.valor = energia_gerada * (fracao_fora_de_hora if fora_de_hora else 1.0)
			moeda.fraca = fora_de_hora
			moeda.deck = gerenciador_deck
			moeda.position = position + Vector2(randf_range(-14, 14), -20)
			get_parent().add_child(moeda)
		Tipo.BORRIFADORA:
			if _tem_gato_na_faixa() and cena_projetil:
				$SomBorrifador.play()
				var proj := cena_projetil.instantiate()
				proj.position = position + Vector2(24, 0)
				get_parent().add_child(proj)

func _tem_gato_na_faixa() -> bool:
	for gato in get_tree().get_nodes_in_group("gatos"):
		if not gato.satisfeito and gato.linha == linha and gato.global_position.x > global_position.x:
			return true
	return false

func receber_mordiscada(valor: float) -> void:
	if tipo == Tipo.CAIXA:
		return
	paciencia_atual -= valor
	if paciencia_atual <= 0.0:
		remover_planta()

func ocupar_caixa() -> bool:
	if tipo != Tipo.CAIXA or caixa_ocupada:
		return false
	caixa_ocupada = true
	modulate = Color(0.8, 0.6, 0.4)
	await get_tree().create_timer(tempo_distracao_caixa, false).timeout
	if is_instance_valid(self):
		remover_planta()
	return true

func remover_planta() -> void:
	planta_recolhida.emit(celula_grid)
	queue_free()
