extends Node

const FASES: Array[String] = [
	"res://cenas/arena/fase_1_dia.tscn",
	"res://cenas/arena/fase_2_noite.tscn",
	"res://cenas/arena/fase_3_final.tscn",
]
const ARQUIVO := "user://progresso.cfg"

var concluidas: Dictionary = {}

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) == OK:
		concluidas = cfg.get_value("fases", "concluidas", {})

func marcar_concluida(caminho: String) -> void:
	if caminho not in FASES:
		return
	concluidas[caminho] = true
	var cfg := ConfigFile.new()
	cfg.set_value("fases", "concluidas", concluidas)
	cfg.save(ARQUIVO)

func esta_concluida(caminho: String) -> bool:
	return concluidas.has(caminho)
