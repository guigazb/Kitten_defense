@tool
class_name TextoCurvo
extends Control

# Texto que acompanha uma curva (usado no aviso da ninhada, que é uma faixa ondulada).
# "desvios" diz quantos pixels cada ponto da largura sobe (-) ou desce (+), da esquerda para a direita.

@export_multiline var texto: String = "Texto":
	set(v): texto = v; queue_redraw()
@export var tamanho_fonte: int = 36:
	set(v): tamanho_fonte = v; queue_redraw()
@export var cor: Color = Color(0.78, 0.26, 0.38):
	set(v): cor = v; queue_redraw()
@export var cor_contorno: Color = Color(1, 0.965, 0.93):
	set(v): cor_contorno = v; queue_redraw()
@export var contorno: int = 10:
	set(v): contorno = v; queue_redraw()
@export var desvios: PackedFloat32Array = [0.0, 0.0]:
	set(v): desvios = v; queue_redraw()

func _draw() -> void:
	var fonte := get_theme_font("font", "Label")
	var linhas := texto.split("\n")
	var altura_linha := fonte.get_height(tamanho_fonte) * 0.9
	var topo := (size.y - altura_linha * linhas.size()) * 0.5 + fonte.get_ascent(tamanho_fonte)
	for n in linhas.size():
		var linha: String = linhas[n]
		var largura := fonte.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x
		var x := (size.x - largura) * 0.5
		var base_y := topo + n * altura_linha
		for i in linha.length():
			var letra := linha.unicode_at(i)
			var avanco := fonte.get_char_size(letra, tamanho_fonte).x
			var meio := x + avanco * 0.5
			var pos := Vector2(meio, base_y + _desvio(meio))
			var angulo := atan2(_desvio(meio + 4.0) - _desvio(meio - 4.0), 8.0)
			draw_set_transform(pos, angulo)
			var canto := Vector2(-avanco * 0.5, 0)
			if contorno > 0:
				draw_char_outline(fonte, canto, linha[i], tamanho_fonte, contorno, cor_contorno)
			draw_char(fonte, canto, linha[i], tamanho_fonte, cor)
			x += avanco
	draw_set_transform(Vector2.ZERO)

# Interpola os desvios de forma suave ao longo da largura.
func _desvio(x: float) -> float:
	if desvios.size() < 2:
		return 0.0
	var t := clampf(x / maxf(size.x, 1.0), 0.0, 1.0) * (desvios.size() - 1)
	var i := mini(int(t), desvios.size() - 2)
	return lerpf(desvios[i], desvios[i + 1], smoothstep(0.0, 1.0, t - i))
