class_name HUDCombate
extends CanvasLayer

@export var gerenciador_deck: GerenciadorDeck
@export var spawner_ondas: SpawnerOndas
@export var arena_grid: ArenaGrid
@export_file("*.tscn") var proxima_fase_caminho: String = ""
## Mostra as dicas de primeira vez (usado na fase 1 até ela ser vencida).
@export var mostrar_dicas: bool = false

@onready var barra_energia: ProgressBar = %BarraEnergia
@onready var label_energia: Label = %LabelEnergia
@onready var barra_onda: ProgressBar = %BarraOnda
@onready var cabeca_gato: TextureRect = %CabecaGato
@onready var icone_proxima: TextureRect = %IconeProxima
@onready var btn_regador: Button = %BtnRegador
@onready var painel_fim: ColorRect = %FundoFim
@onready var label_titulo: Label = %LabelTitulo
@onready var label_resultado: Label = %LabelResultado
@onready var btn_proxima: Button = %BtnProxima

var botoes_cartas: Array[Button] = []
var bandeiras: Array[Control] = []
var pulso_ninhada: Tween
var terminou := false  # evita que vitória e derrota se atropelem

const PARTICULAS := [preload("res://assets/particulas/flor.png"), preload("res://assets/particulas/pata.png")]

func _ready() -> void:
	painel_fim.visible = false
	for filho in %CartasMao.get_children():
		if filho is Button:
			var idx := botoes_cartas.size()
			botoes_cartas.append(filho)
			filho.set_meta("sem_clique", true)  # a carta já tem o próprio som de seleção
			filho.pressed.connect(func(): gerenciador_deck.selecionar_carta(idx))

	gerenciador_deck.energia_alterada.connect(_on_energia_alterada)
	gerenciador_deck.mao_atualizada.connect(_on_mao_atualizada)
	gerenciador_deck.selecao_alterada.connect(_on_selecao_alterada)
	spawner_ondas.progresso_onda_alterado.connect(_on_progresso_onda)
	spawner_ondas.fase_vencida.connect(_on_fase_vencida)
	spawner_ondas.horda_iniciada.connect(_on_horda_iniciada)
	spawner_ondas.horda_terminada.connect(_on_horda_terminada)
	# uma bandeirinha por ninhada; a da ninhada noturna fica azulada
	for i in range(1, spawner_ondas.ninhadas.size()):
		var copia: Control = %MarcaNinhada.duplicate()
		copia.unique_name_in_owner = false
		%MarcaNinhada.add_sibling(copia)
		bandeiras.append(copia)
	bandeiras.push_front(%MarcaNinhada)
	if gerenciador_deck.anoitece_na_ninhada:
		bandeiras[-1].modulate = Color(0.62, 0.7, 1.2)
		bandeiras[-1].tooltip_text = "Aqui a noite cai e chega a última ninhada!"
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
	var caminho := get_tree().current_scene.scene_file_path
	if not Progresso.esta_concluida(caminho):  # quem já venceu a fase não vê de novo
		_mostrar_novidades(Progresso.FASES.find(caminho))

# Na primeira vez numa fase, apresenta as plantas e gatinhos que estreiam nela (jogo pausado).
func _mostrar_novidades(indice: int) -> void:
	for c in Progresso.CARTAS:
		var carta: CartaPlanta = load(c)
		if indice != -1 and carta.fase_desbloqueio == indice:
			%FichasNovas.add_child(Ficha.de_planta(carta, 180))
	for gato in Progresso.GATOS:
		if indice != -1 and gato.fase == indice:
			%FichasNovas.add_child(Ficha.de_gato(gato, 180))
	if %FichasNovas.get_child_count() == 0:
		_comecar()
		return
	%Novidades.visible = true
	get_tree().paused = true
	%BtnComecar.pressed.connect(_comecar, CONNECT_ONE_SHOT)
	%BtnComecar.grab_focus()

func _comecar() -> void:
	%Novidades.visible = false
	get_tree().paused = false
	if mostrar_dicas:
		%Dicas.iniciar(gerenciador_deck, spawner_ondas)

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
			_pintar_carta(botoes_cartas[i], mao[i].cor)
	icone_proxima.texture = proxima.icone if proxima else null
	icone_proxima.tooltip_text = proxima.nome if proxima else ""

# Cada planta tem uma cor de fundo própria, para não confundir (ex.: Babosa e Hortelã são verdes).
func _pintar_carta(botao: Button, cor: Color) -> void:
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		botao.remove_theme_stylebox_override(estado)
		var estilo: StyleBoxFlat = botao.get_theme_stylebox(estado).duplicate()
		match estado:
			"normal": estilo.bg_color = cor
			"hover": estilo.bg_color = cor.lightened(0.35)
			"pressed", "hover_pressed": estilo.bg_color = cor.darkened(0.08)  # borda laranja do tema marca a seleção
			"disabled": estilo.bg_color = cor.lerp(Color(0.85, 0.82, 0.78), 0.6)
		botao.add_theme_stylebox_override(estado, estilo)

func _on_selecao_alterada(indice: int) -> void:
	if indice != -1:
		arena_grid.definir_modo_regador(false)
	for i in range(botoes_cartas.size()):
		botoes_cartas[i].set_pressed_no_signal(i == indice)

# A barra só mostra "quanto falta", sem números. A bandeirinha marca onde chega a ninhada.
func _on_progresso_onda(resolvidos: int, total: int) -> void:
	barra_onda.max_value = total
	_posicionar_bandeiras()
	var tween := create_tween()
	tween.tween_method(_mover_onda, barra_onda.value, float(resolvidos), 0.4)

# Enche a barra e leva a cabecinha de gato junto.
func _mover_onda(valor: float) -> void:
	barra_onda.value = valor
	cabeca_gato.position.x = barra_onda.ratio * barra_onda.size.x - cabeca_gato.size.x * 0.5

# Grande ninhada: aviso grande no meio da tela, cabecinha de gato pulsando e música um pouco mais rápida.
func _posicionar_bandeiras() -> void:
	for i in bandeiras.size():
		bandeiras[i].anchor_left = spawner_ondas.ninhadas[i]
		bandeiras[i].anchor_right = spawner_ondas.ninhadas[i]

func _on_horda_terminada() -> void:
	if pulso_ninhada:
		pulso_ninhada.kill()
	cabeca_gato.scale = Vector2.ONE
	for no in get_tree().current_scene.get_children():
		if no is AudioStreamPlayer and no.autoplay:
			no.pitch_scale = 1.0

func _on_horda_iniciada() -> void:
	var aviso: Control = %AvisoHorda
	aviso.modulate.a = 1.0
	if gerenciador_deck.anoitece_na_ninhada and spawner_ondas.eh_ultima_ninhada() and not gerenciador_deck.fase_noturna:
		%AvisoHorda/Texto.texto = "A noite caiu! Lá vem uma\ngrande ninhada de gatinhos!"
		gerenciador_deck.definir_noite(true)
		_anoitecer()
	aviso.visible = true
	aviso.scale = Vector2(0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(aviso, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.5)
	tw.tween_property(aviso, "modulate:a", 0.0, 0.5)
	tw.tween_callback(aviso.hide)
	cabeca_gato.pivot_offset = cabeca_gato.size * 0.5
	if pulso_ninhada:
		pulso_ninhada.kill()
	pulso_ninhada = create_tween().set_loops()
	pulso_ninhada.tween_property(cabeca_gato, "scale", Vector2(1.3, 1.3), 0.3)
	pulso_ninhada.tween_property(cabeca_gato, "scale", Vector2.ONE, 0.3)
	for no in get_tree().current_scene.get_children():
		if no is AudioStreamPlayer and no.autoplay:
			no.pitch_scale = 1.08

func _exit_tree() -> void:
	Engine.time_scale = 1.0  # nunca deixa a câmera lenta presa ao trocar de cena

# Trava os controles e abaixa a música quando a fase termina.
func _encerrar_partida(duracao_musica: float) -> void:
	terminou = true
	for no in [arena_grid, gerenciador_deck, %MenuPause]:
		no.set_process_unhandled_input(false)
	arena_grid.definir_modo_regador(false)
	gerenciador_deck.selecionar_carta(-1)
	%BtnPause.disabled = true
	if %Dicas.visible:
		%Dicas._esconder()
	for no in get_tree().current_scene.get_children():
		if no is AudioStreamPlayer and no.playing:
			var tw := create_tween().set_ignore_time_scale()
			tw.tween_property(no, "volume_db", -40.0, duracao_musica)
			tw.tween_callback(no.stop)

# O jardim escurece aos poucos: plantas e gatos (CanvasModulate) e o fundo (camada separada).
func _anoitecer() -> void:
	const NOITE := Color(0.72, 0.76, 1.0)
	var tw := create_tween().set_parallel()
	for no in get_tree().current_scene.get_children():
		if no is CanvasModulate:
			tw.tween_property(no, "color", NOITE, 3.0)
	var fundo := get_tree().current_scene.get_node_or_null("Fundo")
	if fundo:
		for parte in fundo.get_children():
			if parte is CanvasItem:
				tw.tween_property(parte, "modulate", Color(0.62, 0.66, 0.95), 3.0)

# Vitória: câmera lenta no último gatinho, música some, jardim comemora e só então o painel.
func _on_fase_vencida() -> void:
	if terminou:
		return
	_encerrar_partida(1.2)
	var seq := create_tween().set_ignore_time_scale()
	seq.tween_callback(func(): Engine.time_scale = 0.35)
	seq.tween_interval(1.1)
	seq.tween_callback(func(): Engine.time_scale = 1.0)
	seq.tween_callback(_comemorar)
	seq.tween_interval(1.9)
	seq.tween_callback(_mostrar_vitoria)

func _comemorar() -> void:
	$SomWin.play()
	# plantas dão dois pulinhos, cada uma num tempo um pouco diferente
	for planta in get_tree().get_nodes_in_group("plantas"):
		var tw: Tween = planta.create_tween()
		tw.tween_interval(randf_range(0.0, 0.25))
		for i in 2:
			tw.tween_property(planta, "position:y", planta.position.y - 14, 0.15).set_ease(Tween.EASE_OUT)
			tw.tween_property(planta, "position:y", planta.position.y, 0.15).set_ease(Tween.EASE_IN)
	# cabecinha de gato chega ao fim da barra e pula
	cabeca_gato.pivot_offset = cabeca_gato.size * 0.5
	var cab := create_tween()
	cab.tween_property(cabeca_gato, "scale", Vector2(1.6, 1.6), 0.18)
	cab.tween_property(cabeca_gato, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	# chuva de florzinhas e patinhas
	for textura in PARTICULAS:
		var chuva := CPUParticles2D.new()
		chuva.texture = textura
		chuva.amount = 26
		chuva.lifetime = 4.0
		chuva.one_shot = true
		chuva.explosiveness = 0.35
		chuva.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5, -30)
		chuva.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		chuva.emission_rect_extents = Vector2(get_viewport().get_visible_rect().size.x * 0.5, 10)
		chuva.direction = Vector2.DOWN
		chuva.spread = 25.0
		chuva.gravity = Vector2(0, 90)
		chuva.initial_velocity_min = 60.0
		chuva.initial_velocity_max = 140.0
		chuva.angular_velocity_min = -120.0
		chuva.angular_velocity_max = 120.0
		chuva.scale_amount_min = 0.45
		chuva.scale_amount_max = 0.9
		add_child(chuva)
		move_child(chuva, %FundoFim.get_index())  # cai por trás do painel de vitória
		chuva.emitting = true
		chuva.finished.connect(chuva.queue_free)

func _mostrar_vitoria() -> void:
	var caminho := get_tree().current_scene.scene_file_path
	var novas := _plantas_liberadas_por(caminho)
	Progresso.marcar_concluida(caminho)
	%BtnReiniciar.text = "Jogar de Novo"
	if proxima_fase_caminho == "":
		_mostrar_fim("Você venceu o jogo!", "Todos os gatinhos dormiram e o jardim está a salvo.", false)
	else:
		var texto := "Todos os gatinhos tiraram uma soneca!"
		if not novas.is_empty():
			texto += "\nNova planta: " + ", ".join(novas) + "!"
		_mostrar_fim("Fase concluída!", texto, true)

# Nomes das plantas que esta vitória libera pela primeira vez.
func _plantas_liberadas_por(caminho: String) -> PackedStringArray:
	var nomes := PackedStringArray()
	var indice := Progresso.FASES.find(caminho)
	if indice == -1 or Progresso.esta_concluida(caminho):
		return nomes
	for c in Progresso.CARTAS:
		var carta: CartaPlanta = load(c)
		if carta.fase_desbloqueio == indice + 1:
			nomes.append(carta.nome)
	return nomes

# Derrota: tudo congela por um instante no gatinho que chegou aos vasos, depois o painel.
func _on_derrota() -> void:
	if terminou:
		return
	_encerrar_partida(0.6)
	get_tree().paused = true
	%IconeFim.visible = false
	$SomLose.play()
	var seq := create_tween()
	seq.tween_interval(1.2)
	seq.tween_callback(_mostrar_fim.bind("Oh, não!", "Um gatinho mordiscou seus vasos!", false))

func _mostrar_fim(titulo: String, texto: String, tem_proxima: bool) -> void:
	get_tree().paused = true
	label_titulo.text = titulo
	label_resultado.text = texto
	btn_proxima.visible = tem_proxima
	painel_fim.visible = true
	# fundo escurece devagar e o painel entra com um pulinho
	var painel: Control = $FundoFim/PainelFim
	painel.pivot_offset = painel.size * 0.5
	painel_fim.modulate.a = 0.0
	painel.scale = Vector2(0.6, 0.6)
	var tw := create_tween().set_parallel()
	tw.tween_property(painel_fim, "modulate:a", 1.0, 0.35)
	tw.tween_property(painel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
