class_name HUDCombate
extends CanvasLayer

@export var gerenciador_deck: GerenciadorDeck
@export var spawner_ondas: SpawnerOndas
@export var arena_grid: ArenaGrid
@export_file("*.tscn") var proxima_fase_caminho: String = ""

@onready var barra_energia: ProgressBar = $PainelSuperior/HBox/BarraEnergia
@onready var label_energia: Label = $PainelSuperior/HBox/LabelEnergia
@onready var label_onda: Label = $PainelSuperior/HBox/LabelOnda
@onready var container_cartas: HBoxContainer = $PainelInferior/HBox/CartasMao
@onready var label_proxima: Label = $PainelInferior/HBox/LabelProxima
@onready var painel_fim: PanelContainer = $PainelFim
@onready var label_resultado: Label = $PainelFim/VBox/LabelResultado
@onready var btn_proxima: Button = $PainelFim/VBox/BtnProxima

var botoes_cartas: Array[Button] = []

func _ready() -> void:
	painel_fim.visible = false
	for filho in container_cartas.get_children():
		if filho is Button:
			var idx := botoes_cartas.size()
			botoes_cartas.append(filho)
			filho.pressed.connect(func(): gerenciador_deck.selecionar_carta(idx))
	
	gerenciador_deck.energia_alterada.connect(_on_energia_alterada)
	gerenciador_deck.mao_atualizada.connect(_on_mao_atualizada)
	gerenciador_deck.selecao_alterada.connect(_on_selecao_alterada)
	spawner_ondas.progresso_onda_alterado.connect(_on_progresso_onda)
	spawner_ondas.fase_vencida.connect(_on_fase_vencida)
	arena_grid.vaso_alcancado.connect(_on_derrota)
	
	$PainelFim/VBox/BtnReiniciar.pressed.connect(_on_reiniciar)
	btn_proxima.pressed.connect(_on_ir_proxima_fase)
	
	# Atualiza estado inicial
	_on_energia_alterada(gerenciador_deck.energia_atual, gerenciador_deck.energia_maxima)
	_on_mao_atualizada(gerenciador_deck.mao_atual, gerenciador_deck._obter_proxima())

func _on_energia_alterada(atual: float, maxima: float) -> void:
	barra_energia.max_value = maxima
	barra_energia.value = atual
	label_energia.text = "Energia: %.1f / %.0f" % [atual, maxima]
	for i in range(botoes_cartas.size()):
		if i < gerenciador_deck.mao_atual.size():
			botoes_cartas[i].disabled = atual < gerenciador_deck.mao_atual[i].custo

func _on_mao_atualizada(mao: Array[CartaPlanta], proxima: CartaPlanta) -> void:
	for i in range(botoes_cartas.size()):
		if i < mao.size():
			botoes_cartas[i].text = "%s\n(Custo: %.0f)" % [mao[i].nome, mao[i].custo]
	label_proxima.text = "Próxima:\n" + (proxima.nome if proxima else "-")

func _on_selecao_alterada(indice: int) -> void:
	for i in range(botoes_cartas.size()):
		botoes_cartas[i].modulate = Color(1.2, 1.2, 0.7) if i == indice else Color.WHITE

func _on_progresso_onda(resolvidos: int, total: int) -> void:
	label_onda.text = "Gatos satisfeitos: %d / %d" % [resolvidos, total]

func _on_fase_vencida() -> void:
	get_tree().paused = true
	painel_fim.visible = true
	$SomWin.play()
	label_resultado.text = "Fase Concluída! Todos os gatinhos tiraram uma soneca!"
	btn_proxima.visible = proxima_fase_caminho != ""

func _on_derrota() -> void:
	get_tree().paused = true
	painel_fim.visible = true
	$SomLose.play()
	label_resultado.text = "Oh não! Um gatinho mordiscou seus vasos!"
	btn_proxima.visible = false

func _on_reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_ir_proxima_fase() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(proxima_fase_caminho)
