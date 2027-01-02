# Piezas del Campo de Pruebas (Edificios y Defensas v2.1): mismas claves que `BASE` en mundo.gd.
# danado: dibujo por debajo del 50 % de integridad · resto: el de la ruina · ruina: queda transitable
# y frena el fuego ligero · bajo: cobertura baja, se tira por encima si está pegada al tirador
# pesa: solo la aplasta un MBT o un ingeniero · abre: un impacto de cañón o HE abre la brecha
# via: puente o peaje, se circula por encima (v2.5) · agua: canal, corta el paso a todo lo que no flota
# pem: además suelta un pulso electromagnético (subestación) · parque: no detiene a nadie, se va
# aplastando al pasar por encima y tapa del fuego ligero
# cadena: al caer detona 0.25 s después (gasolinera)
# parapeto: reduce un 55 % el daño al casco de quien se cubre detrás · suena: audio al romperse
const CLASES := {
	"ed_casa": {"planta": true, "arte": "edificios/casa_sano", "danado": "edificios/casa_danado", "resto": "edificios/casa_ruina", "ruina": true, "w": 367.0, "v": 1150.0, "s": true, "tapa": true, "h": 95.0, "mx": 0.76, "my": 0.76, "llano": true, "cat": "casa"},
	"ed_residencial": {"planta": true, "arte": "edificios/residencial_sano", "danado": "edificios/residencial_danado", "resto": "edificios/residencial_ruina", "ruina": true, "w": 467.0, "v": 1850.0, "s": true, "tapa": true, "h": 175.0, "mx": 0.80, "my": 0.84, "llano": true, "cat": "residencial"},
	"ed_apartamentos": {"planta": true, "arte": "edificios/apartamentos_sano", "danado": "edificios/apartamentos_danado", "resto": "edificios/apartamentos_ruina", "ruina": true, "w": 535.0, "v": 2750.0, "s": true, "tapa": true, "h": 198.0, "mx": 0.86, "my": 0.91, "llano": true, "cat": "apartamentos"},
	"ed_industrial": {"planta": true, "arte": "edificios/industrial_sano", "danado": "edificios/industrial_danado", "resto": "edificios/industrial_ruina", "ruina": true, "w": 646.0, "v": 2100.0, "s": true, "tapa": true, "h": 150.0, "mx": 0.73, "my": 0.86, "llano": true, "cat": "industrial"},
	"ed_gasolinera": {"planta": true, "arte": "edificios/gasolinera_sano", "danado": "edificios/gasolinera_danado", "resto": "edificios/gasolinera_ruina", "ruina": true, "w": 456.0, "v": 450.0, "s": true, "tapa": true, "h": 70.0, "mx": 0.877, "my": 0.862, "llano": true, "cadena": true, "cat": "gasolinera"},
	"ed_supermercado": {"planta": true, "arte": "edificios/supermercado_sano", "danado": "edificios/supermercado_danado", "resto": "edificios/supermercado_ruina", "ruina": true, "w": 730.0, "v": 2400.0, "s": true, "tapa": true, "h": 200.0, "mx": 0.877, "my": 0.862, "llano": true, "cat": "supermercado"},
	"ed_hospital": {"planta": true, "arte": "edificios/hospital_sano", "danado": "edificios/hospital_danado", "resto": "edificios/hospital_ruina", "ruina": true, "suena": "hormigon_quiebra", "w": 768.0, "v": 3400.0, "s": true, "tapa": true, "h": 260.0, "mx": 0.908, "my": 0.914, "llano": true, "cat": "hospital"},
	"ed_subestacion": {"planta": true, "arte": "edificios/subestacion_sano", "danado": "edificios/subestacion_danado", "resto": "edificios/subestacion_ruina", "ruina": true, "w": 563.0, "v": 850.0, "s": true, "tapa": true, "h": 60.0, "mx": 0.96, "my": 0.945, "llano": true, "cadena": true, "pem": true, "cat": "subestacion"},
	"ed_parque": {"planta": true, "arte": "edificios/parque_sano", "danado": "edificios/parque_danado", "resto": "edificios/parque_ruina", "ruina": true, "w": 614.0, "v": 450.0, "bajo": true, "parque": true, "h": 18.0, "mx": 0.96, "my": 0.96, "llano": true, "cat": "parque"},
	"ed_puente": {"planta": true, "arte": "edificios/puente_urbano_sano", "danado": "edificios/puente_urbano_danado", "resto": "edificios/puente_urbano_ruina", "ruina": true, "via": true, "puente": true, "suena": "hormigon_quiebra", "w": 716.8, "v": 2600.0, "bajo": true, "h": 0.0, "mx": 0.98, "my": 0.57, "llano": true, "cat": "puente"},
	"ed_peaje": {"planta": true, "arte": "edificios/peaje_autopista_sano", "danado": "edificios/peaje_autopista_danado", "resto": "edificios/peaje_autopista_ruina", "ruina": true, "via": true, "peaje": true, "suena": "hormigon_quiebra", "w": 665.6, "v": 1400.0, "bajo": true, "h": 0.0, "mx": 0.97, "my": 0.84, "llano": true, "cat": "peaje"},
	"canal_tramo": {"planta": true, "arte": "edificios/canal_tramo", "w": 300.0, "v": 0.0, "s": true, "agua": true, "h": 0.0, "mx": 1.0, "my": 1.0, "llano": true},
	"peaje_isla": {"planta": true, "arte": "edificios/canal_tramo", "w": 314.0, "v": 0.0, "s": true, "bajo": true, "h": 8.0, "mx": 1.0, "my": 0.1, "llano": true},
	"convoy_bus": {"planta": true, "arte": "convoy/bus_refugiados_ruina", "w": 307.0, "v": 0.0, "s": true, "pesa": true, "bajo": true, "h": 20.0, "mx": 0.94, "my": 0.80},
	"convoy_municion": {"planta": true, "arte": "convoy/camion_municion_ruina", "w": 217.6, "v": 0.0, "s": true, "pesa": true, "bajo": true, "h": 18.0, "mx": 0.92, "my": 0.80},
	"convoy_logistica": {"planta": true, "arte": "convoy/camion_logistica_ruina", "w": 217.6, "v": 0.0, "s": true, "pesa": true, "bajo": true, "h": 18.0, "mx": 0.92, "my": 0.80},
	"kit_muro": {"planta": true, "arte": "edificios/kit_muro", "resto": "edificios/kit_muro_roto", "suena": "hormigon_quiebra", "w": 154.0, "v": 260.0, "s": true, "para": true, "pesa": true, "abre": true, "h": 24.0, "mx": 1.0, "my": 0.9},
	"kit_valla": {"planta": true, "arte": "edificios/kit_valla", "resto": "edificios/kit_valla_rota", "suena": "valla_aplasta", "w": 154.0, "v": 40.0, "s": true, "a": true, "bajo": true, "h": 10.0, "mx": 1.0, "my": 1.0},
	"kit_jersey": {"planta": true, "arte": "edificios/kit_jersey", "resto": "edificios/kit_jersey_roto", "suena": "hormigon_quiebra", "w": 82.0, "v": 180.0, "s": true, "pesa": true, "bajo": true, "h": 12.0, "mx": 1.0, "my": 0.9},
	"kit_parapeto": {"planta": true, "arte": "edificios/kit_parapeto", "parapeto": true, "suena": "hormigon_quiebra", "w": 200.0, "v": 600.0, "s": true, "bajo": true, "h": 16.0, "mx": 0.90, "my": 0.62},
	"kit_sedan": {"planta": true, "arte": "edificios/kit_sedan", "quemado": "kit_sedan_quemado", "w": 120.0, "v": 140.0, "s": true, "a": true, "bajo": true, "h": 20.0, "mx": 0.96, "my": 0.86},
	"kit_camion": {"planta": true, "arte": "edificios/kit_camion", "quemado": "kit_camion_quemado", "w": 190.0, "v": 220.0, "s": true, "a": true, "bajo": true, "h": 30.0, "mx": 0.96, "my": 0.86},
	"kit_sedan_quemado": {"planta": true, "arte": "edificios/kit_sedan_quemado", "w": 126.0, "v": 0.0, "s": true, "a": true, "bajo": true, "h": 16.0, "mx": 0.92, "my": 0.84},
	"kit_camion_quemado": {"planta": true, "arte": "edificios/kit_camion_quemado", "w": 194.0, "v": 0.0, "s": true, "a": true, "bajo": true, "h": 24.0, "mx": 0.94, "my": 0.84},
	"def_bunker": {"planta": true, "arte": "edificios/def_bunker", "w": 230.0, "v": 2200.0, "s": true, "tapa": true, "suena": "hormigon_quiebra", "h": 50.0, "mx": 0.94, "my": 0.94},
	"def_dientes": {"planta": true, "arte": "edificios/def_dientes", "w": 307.0, "v": 900.0, "s": true, "bajo": true, "suena": "hormigon_quiebra", "h": 14.0, "mx": 0.98, "my": 0.86}}

# Lo que hay que tener cargado antes de desplegar: cambiar de dibujo en pleno combate no debe dar un tirón.
static func dibujos() -> Array[String]:
	var lista: Array[String] = ["edificios/zona_reparacion", "crateres_asfalto", "crateres_tierra", "edificios/peaje_techo", "edificios/peaje_techo_danado"]
	for tipo: String in CLASES:
		for clave: String in ["arte", "danado", "resto"]:
			var n: String = str((CLASES[tipo] as Dictionary).get(clave, ""))
			if n != "" and not n in lista:
				lista.append(n)
	return lista
