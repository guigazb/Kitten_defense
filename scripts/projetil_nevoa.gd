extends Area2D

@export var velocidade: float = 360.0
@export var poder_distracao: float = 25.0

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	position.x += velocidade * delta
	if position.x > 1400.0:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("gatos") and not area.satisfeito:
		area.receber_distracao(poder_distracao)
		queue_free()
