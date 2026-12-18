extends Control

func _ready() -> void:
	var botoes: Array[Button] = [%BtnFase1, %BtnFase2, %BtnFase3]
	for i in range(botoes.size()):
		var caminho: String = Progresso.FASES[i]
		# Cada botão tem uma patinha escondida, que aparece quando a fase foi vencida.
		botoes[i].get_node("Patinha").visible = Progresso.esta_concluida(caminho)
		botoes[i].pressed.connect(_abrir.bind(caminho))
		# Fase trancada até vencer a anterior.
		if not Progresso.fase_liberada(i):
			botoes[i].disabled = true
			botoes[i].text += "\n(vença a fase %d)" % i
	%BtnVoltar.pressed.connect(_abrir.bind("res://ui/menu_inicio.tscn"))
	%BtnFase1.grab_focus()

func _abrir(caminho: String) -> void:
	get_tree().change_scene_to_file(caminho)
