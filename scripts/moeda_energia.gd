class_name MoedaEnergia
extends Node2D

# Moedinha de energia que sai das plantas produtoras.
# O jogador clica para coletar; se esquecer, ela é coletada sozinha depois de alguns segundos.

const TEMPO_AUTOMATICO := 5.0
const RAIO_CLIQUE := 30.0
const DESTINO := Vector2(40, 50)  # ícone de energia na HUD

var valor: float = 1.0
var deck: GerenciadorDeck
var coletada := false
var fraca := false  # planta fora do seu horário: moeda menor e apagadinha

func _ready() -> void:
	add_to_group("moedas")
	if fraca:
		scale = Vector2(0.65, 0.65)
		modulate = Color(1, 1, 1, 0.75)
	# Pulinho para cima ao nascer.
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:y", position.y - 34, 0.35)
	get_tree().create_timer(TEMPO_AUTOMATICO, false).timeout.connect(coletar)

func _unhandled_input(event: InputEvent) -> void:
	if coletada or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if get_global_mouse_position().distance_to(global_position) <= RAIO_CLIQUE:
		coletar()
		get_viewport().set_input_as_handled()  # o clique não planta nada embaixo da moeda

func coletar() -> void:
	if coletada or not is_inside_tree():
		return
	coletada = true
	if deck:
		deck.adicionar_energia(valor)
	$Som.play()
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "global_position", DESTINO, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", scale * 0.5, 0.45)
	tween.chain().tween_callback(queue_free)
