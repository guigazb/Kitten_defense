class_name CartaPlanta
extends Resource

@export var nome: String = "Hortelã Borrifadora"
@export var custo: float = 2.0
@export var icone: Texture2D
@export var cena_planta: PackedScene
@export_multiline var descricao: String = ""
## Índice da fase em que a planta aparece (0 = desde o início). Liberada quando a fase anterior é vencida.
@export var fase_desbloqueio: int = 0
## Cor de fundo da carta na mão e na ficha.
@export var cor: Color = Color(1, 0.965, 0.902)
