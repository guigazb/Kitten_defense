extends TextureButton

# Botão de mutar: o estado fica no Progresso, então todos os botões e a tecla M ficam iguais.

@export var icone_ligado: Texture2D
@export var icone_desligado: Texture2D

func _ready() -> void:
	pressed.connect(Progresso.alternar_som)
	Progresso.som_alterado.connect(_atualizar)
	_atualizar(Progresso.som_ligado)

func _atualizar(ligado: bool) -> void:
	texture_normal = icone_ligado if ligado else icone_desligado
	tooltip_text = "Som ligado (M para mutar)" if ligado else "Som desligado (M para ligar)"
