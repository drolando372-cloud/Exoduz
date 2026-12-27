# Alterna entre el menú y la operación.
extends Node

const Sonido := preload("res://scripts/nucleo/sonido.gd")
const Menu := preload("res://scripts/interfaz/menu.gd")
const Operacion := preload("res://scripts/operacion/operacion.gd")
const Prueba := preload("res://scripts/nucleo/prueba.gd")

var datos: Dictionary
var sonido: Node
var actual: Node
# Vacío: Autopista Norte. Con nombre: zona de muestra.
var zona := ""

func _ready() -> void:
	datos = Guardado.cargar()
	Calidad.aplicar(datos)
	sonido = Sonido.new()
	add_child(sonido)
	sonido.activar(datos.sonido == 1)
	if OS.get_cmdline_user_args().has("--prueba"):
		var prueba := Prueba.new()
		prueba.principal = self
		add_child(prueba)
	menu()

func _cambiar(nodo: Node) -> void:
	if actual != null:
		actual.queue_free()
	actual = nodo
	nodo.principal = self
	add_child(nodo)

func menu() -> void:
	sonido.motor(-1.0)
	_cambiar(Menu.new())

func desplegar(cual: String = "") -> void:
	zona = cual
	Calidad.aplicar(datos)
	_cambiar(Operacion.new())
