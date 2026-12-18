class_name GatoBase
extends Area2D

signal gato_satisfeito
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

@onready var sprite: AnimatedSprite2D = $Animacao

func _ready() -> void:
	add_to_group("gatos")
	escala_original = sprite.scale
	cor_original = sprite.modulate
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	sprite.play("andando")
	$SomMiado.play()

func _physics_process(delta: float) -> void:
	if satisfeito or preso_na_caixa:
		return
	
	if is_instance_valid(planta_alvo):
		_animar("atacando")
		planta_alvo.receber_mordiscada(poder_mordiscar * delta)
	else:
		planta_alvo = null
		_animar("andando")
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

# Só troca quando muda, para a animação não reiniciar a cada quadro.
func _animar(nome: StringName) -> void:
	if sprite.animation != nome:
		sprite.play(nome)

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
	sprite.visible = true
	_animar("dormindo")
	$SomRonron.play()
	# Conta na hora em que dorme, não quando some: assim a barra de onda acompanha o que se vê.
	gato_satisfeito.emit()
	await get_tree().create_timer(2.5, false).timeout
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)

func _on_area_entered(area: Area2D) -> void:
	if satisfeito or preso_na_caixa:
		return
	if area is PlantaBase and area.linha == linha:
		if area.tipo == PlantaBase.Tipo.CAIXA and not area.caixa_ocupada:
			area.ocupar_caixa()
			preso_na_caixa = true
			sprite.visible = false  # o gato está dentro da caixa
			await get_tree().create_timer(area.tempo_distracao_caixa, false).timeout
			if is_instance_valid(self) and not satisfeito:
				preso_na_caixa = false
				sprite.visible = true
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
