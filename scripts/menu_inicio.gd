extends Control

func _ready() -> void:
	%BtnJogar.pressed.connect(_abrir.bind(Progresso.FASES[0]))
	%BtnFases.pressed.connect(_abrir.bind("res://ui/menu_fases.tscn"))
	%BtnSair.pressed.connect(func(): get_tree().quit())
	%BtnSair.visible = not OS.has_feature("web")
	%BtnJogar.grab_focus()

func _abrir(caminho: String) -> void:
	get_tree().change_scene_to_file(caminho)
