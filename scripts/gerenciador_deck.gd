class_name GerenciadorDeck
extends Node

signal energia_alterada(atual: float, maxima: float)
signal mao_atualizada(mao: Array[CartaPlanta], proxima: CartaPlanta)
signal selecao_alterada(indice: int)

@export var energia_inicial: float = 4.0
@export var energia_maxima: float = 10.0
@export var regeneracao_por_seg: float = 0.85
@export var baralho_completo: Array[CartaPlanta] = []

var energia_atual: float
var mao_atual: Array[CartaPlanta] = []
var fila_compra: Array[CartaPlanta] = []
var indice_selecionado: int = -1

func _ready() -> void:
	energia_atual = energia_inicial
	_iniciar_deck()

func _process(delta: float) -> void:
	if energia_atual < energia_maxima:
		energia_atual = minf(energia_atual + regeneracao_por_seg * delta, energia_maxima)
		energia_alterada.emit(energia_atual, energia_maxima)

func _iniciar_deck() -> void:
	var copia := baralho_completo.duplicate()
	copia.shuffle()
	mao_atual = copia.slice(0, 4)
	fila_compra = copia.slice(4)
	mao_atualizada.emit(mao_atual, _obter_proxima())

func selecionar_carta(indice: int) -> void:
	if indice < 0 or indice >= mao_atual.size():
		indice_selecionado = -1
	else:
		indice_selecionado = indice
	selecao_alterada.emit(indice_selecionado)

func tentar_jogar_carta_selecionada() -> CartaPlanta:
	if indice_selecionado == -1:
		return null
	var carta := mao_atual[indice_selecionado]
	if energia_atual < carta.custo:
		return null
	
	energia_atual -= carta.custo
	energia_alterada.emit(energia_atual, energia_maxima)
	
	# Rotaciona o baralho estilo Clash Royale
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
