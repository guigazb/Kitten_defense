extends Node

# Guarda o que precisa sobreviver entre sessões: fases vencidas e som ligado/desligado.

signal som_alterado(ligado: bool)

const FASES: Array[String] = [
	"res://cenas/arena/fase_1_dia.tscn",
	"res://cenas/arena/fase_2_noite.tscn",
	"res://cenas/arena/fase_3_final.tscn",
]
# Todas as plantas do jogo, na ordem do menu de plantas.
const CARTAS: Array[String] = [
	"res://dados/carta_girassol.tres",
	"res://dados/carta_babosa.tres",
	"res://dados/carta_hortela.tres",
	"res://dados/carta_flor_da_lua.tres",
	"res://dados/carta_caixa.tres",
]
# Gatinhos do jogo. "fase" = índice da fase em que ele aparece pela primeira vez.
const GATOS: Array[Dictionary] = [
	{"nome": "Gato Barril", "fase": 0, "imagem": "res://assets/gatos/carta_gato_comum.png",
		"descricao": "Anda pela fileira e mordisca a primeira planta que encontra."},
	{"nome": "Gato Atendente", "fase": 0, "imagem": "res://assets/gatos/carta_gato_gordinho.png",
		"descricao": "Lento e fofo, mas demora muito para ficar com sono."},
	{"nome": "Siamês", "fase": 1, "imagem": "res://assets/gatos/carta_gato_siames.png",
		"descricao": "Rápido e ágil: pula por cima da primeira planta do caminho."},
]
const ARQUIVO := "user://progresso.cfg"

var concluidas: Dictionary = {}
var som_ligado: bool = true
var som_clique := AudioStreamPlayer.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # a tecla M funciona até com o jogo pausado
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) == OK:
		concluidas = cfg.get_value("fases", "concluidas", {})
		som_ligado = cfg.get_value("opcoes", "som_ligado", true)
	AudioServer.set_bus_mute(0, not som_ligado)
	# Todo botão do jogo faz "clique", exceto os que pedem silêncio (meta "sem_clique").
	som_clique.stream = preload("res://audio/sfx/passar_cartas.wav")
	som_clique.volume_db = -8.0
	add_child(som_clique)
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(no: Node) -> void:
	if no is BaseButton:
		no.pressed.connect(_tocar_clique.bind(no))

func _tocar_clique(botao: BaseButton) -> void:
	if not botao.has_meta("sem_clique"):
		som_clique.play()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		alternar_som()

func marcar_concluida(caminho: String) -> void:
	if caminho not in FASES:
		return
	concluidas[caminho] = true
	_salvar()

func esta_concluida(caminho: String) -> bool:
	return concluidas.has(caminho)

# Uma fase está liberada se é a primeira ou se a anterior já foi vencida.
func fase_liberada(indice: int) -> bool:
	return indice <= 0 or esta_concluida(FASES[indice - 1])

func planta_liberada(carta: CartaPlanta) -> bool:
	return fase_liberada(carta.fase_desbloqueio)

func alternar_som() -> void:
	som_ligado = not som_ligado
	AudioServer.set_bus_mute(0, not som_ligado)
	som_alterado.emit(som_ligado)
	_salvar()

func _salvar() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("fases", "concluidas", concluidas)
	cfg.set_value("opcoes", "som_ligado", som_ligado)
	cfg.save(ARQUIVO)
