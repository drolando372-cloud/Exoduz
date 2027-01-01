# Alterna entre portada, hangar y misión.
extends Node

const Sonido := preload("res://scripts/nucleo/sonido.gd")
const Menu := preload("res://scripts/interfaz/menu.gd")
const Hangar := preload("res://scripts/interfaz/hangar.gd")
const Carga := preload("res://scripts/interfaz/carga.gd")
const Operacion := preload("res://scripts/operacion/operacion.gd")
const Prueba := preload("res://scripts/nucleo/prueba.gd")

var datos: Dictionary
var sonido: Node
var actual: Node
# Nombre de la misión: su guion y su mapa se llaman igual.
var mision := "prologo"
# Asegurado su puesto de control, una misión se retoma desde él.
var desde_puesto := false

func _ready() -> void:
	datos = Guardado.cargar()
	Calidad.aplicar(datos)
	sonido = Sonido.new()
	add_child(sonido)
	sonido.activar(datos)
	if OS.get_cmdline_user_args().has("--prueba"):
		var prueba := Prueba.new()
		prueba.principal = self
		add_child(prueba)
	if datos.get("puestos") is Dictionary and not datos.puestos.is_empty():
		datos.puestos.clear()
		Guardado.guardar(datos)
	menu()

func _cambiar(nodo: Node) -> void:
	if actual != null:
		actual.queue_free()
	sonido.callar_lazos()
	Trazo.sol = Vector2.ZERO
	actual = nodo
	nodo.principal = self
	add_child(nodo)

func menu() -> void:
	sonido.motor(-1.0)
	sonido.musica(0.0)
	sonido.musica_estado("menu")
	_cambiar(Menu.new())

func hangar(hoja: String = "") -> void:
	sonido.motor(-1.0)
	sonido.musica(0.0)
	sonido.musica_estado("calma")
	var taller := Hangar.new()
	taller.hoja = hoja
	_cambiar(taller)

func intro() -> void:
	# La historia empieza dentro del juego.
	desplegar("prologo", false)

func desplegar(cual: String, puesto: bool = false) -> void:
	sonido.musica_estado("calma")
	mision = cual
	# Retomar a mitad es solo para las pruebas: la partida siempre empieza la operación desde el principio.
	desde_puesto = puesto
	if not puesto and datos.get("puestos") is Dictionary and datos.puestos.has(cual):
		datos.puestos.erase(cual)
		Guardado.guardar(datos)
	Calidad.aplicar(datos)
	var carga := Carga.new()
	_cambiar(carga)
	await carga.lista
	if actual == carga:
		_cambiar(Operacion.new())
