extends PanelContainer

# Dicas da fase 1: cada uma espera o jogador fazer o que ela ensina antes de passar para a próxima.

const PASSOS: Array[String] = [
	"Clique numa carta (ou aperte 1 a 4) para escolher uma planta.",
	"Agora clique numa casa do jardim para plantar.",
	"Clique nas moedinhas que o Girassol solta! Hortelãs borrifam névoa e dão sono nos gatos.",
	"Plantou no lugar errado? Use o regador (R ou botão direito) para recolher.",
]

var passo := -1

func iniciar(deck: GerenciadorDeck, spawner: SpawnerOndas) -> void:
	deck.selecao_alterada.connect(func(i: int): if passo == 0 and i != -1: _mostrar(1))
	deck.mao_atualizada.connect(func(_m, _p): if passo == 1: _mostrar(2))
	spawner.progresso_onda_alterado.connect(func(r: int, _t: int): if passo == 2 and r > 0: _mostrar(3))
	spawner.horda_iniciada.connect(_esconder)
	_mostrar(0)

func _mostrar(n: int) -> void:
	passo = n
	%Texto.text = PASSOS[n]
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	if n == PASSOS.size() - 1:
		await get_tree().create_timer(7.0, false).timeout
		if passo == n:
			_esconder()

func _esconder() -> void:
	passo = PASSOS.size()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.4)
	tween.tween_callback(hide)
