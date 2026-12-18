extends CanvasLayer

func _ready() -> void:
	visible = false
	%BtnContinuar.pressed.connect(alternar)
	%BtnReiniciar.pressed.connect(_reiniciar)
	%BtnMenu.pressed.connect(_ir_para_menu)

func _unhandled_input(event: InputEvent) -> void:
	var apertou_espaco: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE
	if event.is_action_pressed("ui_cancel") or apertou_espaco:
		alternar()
		get_viewport().set_input_as_handled()

func alternar() -> void:
	# Pausado sem este menu aberto = painel de vitória/derrota na tela.
	if get_tree().paused and not visible:
		return
	visible = not visible
	get_tree().paused = visible
	if visible:
		%BtnContinuar.grab_focus()

func _reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _ir_para_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/menu_inicio.tscn")
