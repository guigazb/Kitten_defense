extends Control

func _ready() -> void:
	%BtnJogar.pressed.connect(_abrir.bind(_proxima_fase()))
	%BtnFases.pressed.connect(_abrir.bind("res://ui/menu_fases.tscn"))
	%BtnPlantas.pressed.connect(_abrir.bind("res://ui/menu_plantas.tscn"))
	%BtnSair.pressed.connect(func(): get_tree().quit())
	%BtnSair.visible = not OS.has_feature("web")
	%BtnJogar.grab_focus()

func _abrir(caminho: String) -> void:
	get_tree().change_scene_to_file(caminho)

# "Jogar" continua de onde o jogador parou: a primeira fase ainda não vencida.
func _proxima_fase() -> String:
	for caminho in Progresso.FASES:
		if not Progresso.esta_concluida(caminho):
			return caminho
	return Progresso.FASES[0]
