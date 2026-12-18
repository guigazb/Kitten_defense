class_name Ficha

# Monta a ficha de uma planta ou gatinho (imagem, nome e texto).
# Usada no menu de Plantas e no cartão de novidades antes de cada fase.
static func criar(imagem: Texture2D, nome: String, texto: String, bloqueada := false, largura := 190.0, cor := Color.TRANSPARENT) -> PanelContainer:
	var painel := PanelContainer.new()
	if cor.a > 0.0:
		var estilo: StyleBoxFlat = painel.get_theme_stylebox("panel").duplicate()
		estilo.bg_color = cor
		painel.add_theme_stylebox_override("panel", estilo)
	painel.custom_minimum_size = Vector2(largura, 290)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	painel.add_child(vbox)

	var icone := TextureRect.new()
	icone.texture = imagem
	icone.custom_minimum_size = Vector2(0, 110)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if bloqueada:
		icone.modulate = Color(0.25, 0.15, 0.18, 0.75)  # silhueta
	vbox.add_child(icone)

	var titulo := Label.new()
	titulo.text = "???" if bloqueada else nome
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 22)
	vbox.add_child(titulo)

	var descricao := Label.new()
	descricao.text = texto
	descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	descricao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	descricao.add_theme_font_size_override("font_size", 15)
	vbox.add_child(descricao)
	return painel

static func de_planta(carta: CartaPlanta, largura := 190.0) -> PanelContainer:
	if not Progresso.planta_liberada(carta):
		return criar(carta.icone, carta.nome, "", true, largura)
	return criar(carta.icone, carta.nome, "Custo: %.0f\n\n%s" % [carta.custo, carta.descricao], false, largura, carta.cor.lightened(0.45))

static func de_gato(gato: Dictionary, largura := 190.0) -> PanelContainer:
	if not Progresso.fase_liberada(gato.fase):
		return criar(load(gato.imagem), gato.nome, "", true, largura)
	return criar(load(gato.imagem), gato.nome, gato.descricao, false, largura)
