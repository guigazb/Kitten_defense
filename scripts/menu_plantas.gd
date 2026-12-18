extends Control

# Mostra as plantas e os gatinhos. Os ainda bloqueados aparecem como silhueta.

func _ready() -> void:
	for caminho in Progresso.CARTAS:
		%Cartas.add_child(Ficha.de_planta(load(caminho)))
	for gato in Progresso.GATOS:
		%Gatos.add_child(Ficha.de_gato(gato))
	%BtnAbaPlantas.pressed.connect(_mostrar_aba.bind(false))
	%BtnAbaGatos.pressed.connect(_mostrar_aba.bind(true))
	_mostrar_aba(false)
	%BtnVoltar.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/menu_inicio.tscn"))
	%BtnVoltar.grab_focus()

func _mostrar_aba(gatos: bool) -> void:
	%Cartas.visible = not gatos
	%Gatos.visible = gatos
	%BtnAbaPlantas.set_pressed_no_signal(not gatos)
	%BtnAbaGatos.set_pressed_no_signal(gatos)
