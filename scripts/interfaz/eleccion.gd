# En el museo: qué tanque viejo sacar. Dos países y tres clases; el juego espera.
extends Papel

signal elegido(id: String)
const RAMAS := [["Estados Unidos", "b_eeuu", ["m8", "m4a3e8", "m26"]], ["Rusia", "b_rusia", ["brdm1", "t34_85m", ""]]]
const CLASES := ["Ligero", "Medio", "Pesado"]
const DICE := ["Rápido y frágil. Ve primero y se va antes.", "Equilibrado: el de siempre.", "Lento. Aguanta y pega como ninguno."]
var cual := "m4a3e8"
var _fichas := {}

func _empieza() -> void:
	for f in 2:
		for i in 3:
			var id: String = RAMAS[f][2][i]
			if id != "":
				_fichas[id] = i
				_tanque(Datos.vehiculo(id), [0, 0, 0, 0], Rect2(HOJA + _hueco_de(f, i).position + Vector2(16, 40), Vector2(268, 100)), _encima)

func _hueco_de(f: int, i: int) -> Rect2:
	return Rect2(196 + i * 324, 112 + f * 182, 300, 170)

func _draw() -> void:
	_libro("", [])
	_titulo("Elija su tanque")
	for i in 3:
		_centro(Rect2(196 + i * 324, 74, 300, 34), CLASES[i], 28)
	for f in 2:
		_imagen(Datos.arte(RAMAS[f][1]), Rect2(34, 142 + f * 182, 128, 84), false, Color(0.95, 0.90, 0.82))
		_centro(Rect2(24, 230 + f * 182, 148, 26), RAMAS[f][0], 17, TINTA, _letra)
		for i in 3:
			var r := _hueco_de(f, i)
			var id: String = RAMAS[f][2][i]
			if id == "":
				_punteado(r)
				_centro(r, "Pedestal vacío", 26, Color(TINTA, 0.55))
			else:
				var v := Datos.vehiculo(id)
				_carta(r, v, "Poder %d" % Piezas.poder(v, [0, 0, 0, 0]), id == cual, _marcar.bind(id))
	var suyo := Datos.vehiculo(cual)
	_texto(Vector2(34, 478), 720, DICE[_fichas[cual]], 28, ROJA, _gruesa)
	_texto(Vector2(34, 512), 720, "Aguante %d, velocidad %d, cañón de %s con %.1f segundos de recarga." % [int(suyo.integridad), int(suyo.velocidad), suyo.calibre, suyo.recarga], 24)
	_boton(Rect2(844, 480, 300, 64), "ESTE", confirmar, LLENO, 32)

func confirmar() -> void:
	elegido.emit(cual)

func _marcar(id: String) -> void:
	cual = id
	queue_redraw()
