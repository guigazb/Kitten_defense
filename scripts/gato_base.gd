class_name GatoBase
extends Area2D

signal gato_saiu_feliz
signal gato_chegou_nos_vasos

@export var velocidade: float = 42.0
@export var distracao_max: float = 100.0
@export var poder_mordiscar: float = 18.0
@export var pode_pular: bool = false

var linha: int = 0
var distracao_atual: float = 0.0
var satisfeito: bool = false
var ja_pulou: bool = false
var preso_na_caixa: bool = false
var planta_alvo: PlantaBase = null
var escala_original: Vector2 = Vector2.ONE
var cor_original: Color = Color.WHITE

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("gatos")
	escala_original = sprite.scale
	cor_original = sprite.modulate
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	$SomMiado.play()

func _physics_process(delta: float) -> void:
	if satisfeito:
		position.x += velocidade * 1.6 * delta
		if position.x > 1350.0:
			gato_saiu_feliz.emit()
			queue_free()
		return
	
	if preso_na_caixa:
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
	_animar_acerto()
	if distracao_atual >= distracao_max:
		_ficar_satisfeito()

func _animar_acerto() -> void:
	var tween := create_tween().set_parallel(true)
	sprite.modulate = Color(1.4, 1.9, 2.2)
	sprite.scale = escala_original * Vector2(1.15, 0.88)
	tween.tween_property(sprite, "modulate", cor_original, 0.16)
	tween.tween_property(sprite, "scale", escala_original, 0.16)
	$CPUParticles2D.restart()

func _ficar_satisfeito() -> void:
	satisfeito = true
	preso_na_caixa = false
	planta_alvo = null
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	sprite.flip_h = true
	modulate = Color(1.0, 0.85, 0.95)
	$SomRonron.play()

func _on_area_entered(area: Area2D) -> void:
	if satisfeito or preso_na_caixa:
		return
	if area is PlantaBase and area.linha == linha:
		if area.tipo == PlantaBase.Tipo.CAIXA and not area.caixa_ocupada:
			area.ocupar_caixa()
			preso_na_caixa = true
			await get_tree().create_timer(area.tempo_distracao_caixa, false).timeout
			if is_instance_valid(self) and not satisfeito:
				preso_na_caixa = false
				receber_distracao(distracao_max * 0.4)
			return
		
		if pode_pular and not ja_pulou:
			ja_pulou = true
			_executar_pulo()
			return
		
		planta_alvo = area

func _executar_pulo() -> void:
	$SomPulo.play()
	var tween := create_tween()
	tween.tween_property(self, "position", position + Vector2(-96.0, -28.0), 0.2)
	tween.tween_property(self, "position", position + Vector2(-96.0, 0.0), 0.2)

func _on_area_exited(area: Area2D) -> void:
	if area == planta_alvo:
		planta_alvo = null
