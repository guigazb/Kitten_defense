class_name HUDCombate
extends CanvasLayer

@export var gerenciador_deck: GerenciadorDeck
@export var spawner_ondas: SpawnerOndas
@export var arena_grid: ArenaGrid
@export_file("*.tscn") var proxima_fase_caminho: String = ""

@onready var barra_energia: ProgressBar = %BarraEnergia
@onready var label_energia: Label = %LabelEnergia
@onready var barra_onda: ProgressBar = %BarraOnda
@onready var cabeca_gato: TextureRect = %CabecaGato
@onready var label_onda: Label = %LabelOnda
@onready var icone_proxima: TextureRect = %IconeProxima
@onready var btn_regador: Button = %BtnRegador
@onready var painel_fim: ColorRect = %FundoFim
@onready var label_titulo: Label = %LabelTitulo
@onready var label_resultado: Label = %LabelResultado
@onready var btn_proxima: Button = %BtnProxima

var botoes_cartas: Array[Button] = []

func _ready() -> void:
	painel_fim.visible = false
	for filho in %CartasMao.get_children():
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
	arena_grid.modo_regador_alterado.connect(btn_regador.set_pressed_no_signal)

	btn_regador.toggled.connect(arena_grid.definir_modo_regador)
	%BtnPause.pressed.connect(%MenuPause.alternar)
	%BtnReiniciar.pressed.connect(_on_reiniciar)
	%BtnMenu.pressed.connect(_on_voltar_menu)
	btn_proxima.pressed.connect(_on_ir_proxima_fase)

	# Atualiza estado inicial
	_on_energia_alterada(gerenciador_deck.energia_atual, gerenciador_deck.energia_maxima)
	_on_mao_atualizada(gerenciador_deck.mao_atual, gerenciador_deck._obter_proxima())
	_on_progresso_onda(spawner_ondas.gatos_finalizados, spawner_ondas.total_gatos_onda)

func _on_energia_alterada(atual: float, maxima: float) -> void:
	barra_energia.max_value = maxima
	barra_energia.value = atual
	label_energia.text = "%.1f / %.0f" % [atual, maxima]
	for i in range(botoes_cartas.size()):
		if i < gerenciador_deck.mao_atual.size():
			botoes_cartas[i].disabled = atual < gerenciador_deck.mao_atual[i].custo

func _on_mao_atualizada(mao: Array[CartaPlanta], proxima: CartaPlanta) -> void:
	for i in range(botoes_cartas.size()):
		if i < mao.size():
			botoes_cartas[i].text = "%s\nCusto: %.0f" % [mao[i].nome, mao[i].custo]
			botoes_cartas[i].icon = mao[i].icone
	icone_proxima.texture = proxima.icone if proxima else null
	icone_proxima.tooltip_text = proxima.nome if proxima else ""

func _on_selecao_alterada(indice: int) -> void:
	if indice != -1:
		arena_grid.definir_modo_regador(false)
	for i in range(botoes_cartas.size()):
		botoes_cartas[i].set_pressed_no_signal(i == indice)

func _on_progresso_onda(resolvidos: int, total: int) -> void:
	label_onda.text = "%d / %d" % [resolvidos, total]
	barra_onda.max_value = total
	var tween := create_tween()
	tween.tween_method(_mover_onda, barra_onda.value, float(resolvidos), 0.4)

# Enche a barra e leva a cabecinha de gato junto.
func _mover_onda(valor: float) -> void:
	barra_onda.value = valor
	cabeca_gato.position.x = barra_onda.ratio * barra_onda.size.x - cabeca_gato.size.x * 0.5

func _on_fase_vencida() -> void:
	Progresso.marcar_concluida(get_tree().current_scene.scene_file_path)
	%BtnReiniciar.text = "Jogar de Novo"
	$SomWin.play()
	if proxima_fase_caminho == "":
		_mostrar_fim("Você venceu o jogo!", "Todos os gatinhos dormiram e o jardim está a salvo.", false)
	else:
		_mostrar_fim("Fase concluída!", "Todos os gatinhos tiraram uma soneca!", true)

func _on_derrota() -> void:
	%IconeFim.visible = false
	$SomLose.play()
	_mostrar_fim("Oh, não!", "Um gatinho mordiscou seus vasos!", false)

func _mostrar_fim(titulo: String, texto: String, tem_proxima: bool) -> void:
	get_tree().paused = true
	label_titulo.text = titulo
	label_resultado.text = texto
	btn_proxima.visible = tem_proxima
	painel_fim.visible = true
	(btn_proxima if tem_proxima else %BtnReiniciar).grab_focus()

func _on_reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_ir_proxima_fase() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(proxima_fase_caminho)

func _on_voltar_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/menu_inicio.tscn")
