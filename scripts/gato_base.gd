class_name GatoBase
extends Area2D

signal gato_saiu_feliz
signal gato_chegou_nos_vasos

@export var velocidade: float = 42.0
@export var distracao_max: float = 100.0
@export var poder_mordiscar: float = 18.0
@export var imune_vento: bool = false

var linha: int = 0
var distracao_atual: float = 0.0
var satisfeito: bool = false
var planta_alvo: PlantaBase = null

func _ready() -> void:
	add_to_group("gatos")
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

func _physics_process(delta: float) -> void:
	if satisfeito:
		# Sai ronronando de volta para fora da tela
		position.x += velocidade * 1.6 * delta
		if position.x > 1350.0:
			gato_saiu_feliz.emit()
			queue_free()
		return
	
	if is_instance_valid(planta_alvo):
		planta_alvo.receber_mordiscada(poder_mordiscar * delta)
	else:
		planta_alvo = null
		position.x -= velocidade * delta
		if position.x < -30.0:
			gato_chegou_nos_vasos.emit()
			queue_free()

func receber_distracao(valor: float) -> void:
	if satisfeito:
		return
	distracao_atual += valor
	if distracao_atual >= distracao_max:
		_ficar_satisfeito()

func _ficar_satisfeito() -> void:
	satisfeito = true
	planta_alvo = null
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	# Feedback visual temporário: vira de costas e ganha tom rosado/sonolento
	$Sprite2D.flip_h = true
	modulate = Color(1.0, 0.85, 0.95)

func _on_area_entered(area: Area2D) -> void:
	if not satisfeito and area is PlantaBase and area.linha == linha:
		planta_alvo = area

func _on_area_exited(area: Area2D) -> void:
	if area == planta_alvo:
		planta_alvo = null
