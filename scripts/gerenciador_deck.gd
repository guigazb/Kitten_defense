class_name GerenciadorDeck
extends Node

signal energia_alterada(atual: float, maxima: float)
signal mao_atualizada(mao: Array[CartaPlanta], proxima: CartaPlanta)
signal selecao_alterada(indice: int)
signal noite_alterada(noturna: bool)

@export var fase_noturna: bool = false
## Se ligado, a noite cai quando chega a grande ninhada (fase 3).
@export var anoitece_na_ninhada: bool = false
@export var energia_inicial: float = 4.0
@export var energia_maxima: float = 10.0
@export var regeneracao_dia: float = 0.85
@export var regeneracao_noite: float = 0.15
@export var baralho_completo: Array[CartaPlanta] = []

var energia_atual: float
var mao_atual: Array[CartaPlanta] = []
var fila_compra: Array[CartaPlanta] = []
var indice_selecionado: int = -1

func definir_noite(noturna: bool) -> void:
	fase_noturna = noturna
	noite_alterada.emit(noturna)

func _ready() -> void:
	energia_atual = energia_inicial
	_iniciar_deck()

func _process(delta: float) -> void:
	var taxa := regeneracao_noite if fase_noturna else regeneracao_dia
	if energia_atual < energia_maxima:
		energia_atual = minf(energia_atual + taxa * delta, energia_maxima)
		energia_alterada.emit(energia_atual, energia_maxima)

func _iniciar_deck() -> void:
	var copia := baralho_completo.duplicate()
	copia.shuffle()
	mao_atual = copia.slice(0, 4)
	fila_compra = copia.slice(4)
	mao_atualizada.emit(mao_atual, _obter_proxima())

func selecionar_carta(indice: int) -> void:
	if indice < 0 or indice >= mao_atual.size() or indice == indice_selecionado:
		indice_selecionado = -1
	else:
		indice_selecionado = indice
		$SomSelecao.play()
	selecao_alterada.emit(indice_selecionado)

func tentar_jogar_carta_selecionada() -> CartaPlanta:
	if indice_selecionado == -1:
		return null
	var carta := mao_atual[indice_selecionado]
	if energia_atual < carta.custo:
		$SemEnergia.play()
		return null
	
	energia_atual -= carta.custo
	energia_alterada.emit(energia_atual, energia_maxima)
	
	fila_compra.append(carta)
	mao_atual[indice_selecionado] = fila_compra.pop_front()
	indice_selecionado = -1
	
	selecao_alterada.emit(-1)
	mao_atualizada.emit(mao_atual, _obter_proxima())
	return carta

func adicionar_energia(valor: float) -> void:
	energia_atual = minf(energia_atual + valor, energia_maxima)
	energia_alterada.emit(energia_atual, energia_maxima)

func _obter_proxima() -> CartaPlanta:
	return fila_compra[0] if not fila_compra.is_empty() else null

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1: selecionar_carta(0)
			KEY_2: selecionar_carta(1)
			KEY_3: selecionar_carta(2)
			KEY_4: selecionar_carta(3)
