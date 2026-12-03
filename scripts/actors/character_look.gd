class_name CharacterLook
extends Resource
## Aspecto de un personaje (el jugador y cada aldeano). Es un recurso, así que se edita
## en el Inspector dentro de data/npcs/*.tres, y se guarda con la partida mediante
## to_dict() / from_dict(). Qué opciones existen y cómo se dibujan lo decide CharacterCatalog.

## Tono de piel: 1 a 4.
@export_range(1, 4) var skin: int = 1
@export_enum("male", "female") var eyes_style: String = "male"
@export_enum("black", "blue", "brown", "green") var eyes_color: String = "blue"
@export_enum("fawn", "iridessa", "josh", "lyria", "sebastian", "silvermist", "standard") var hair_style: String = "josh"
@export_enum("black", "blonde", "brown", "ginger") var hair_color: String = "brown"
## "none" o el color de la barba.
@export_enum("none", "black", "blonde", "brown", "ginger") var beard: String = "none"
## Ids de CharacterCatalog.ITEMS ("" = nada, salvo la ropa, que siempre lleva algo).
@export var outfit: String = "outfit_blue"
@export var hat: String = ""
@export var face: String = ""


func copy() -> CharacterLook:
	var result := CharacterLook.new()
	result.skin = skin
	result.eyes_style = eyes_style
	result.eyes_color = eyes_color
	result.hair_style = hair_style
	result.hair_color = hair_color
	result.beard = beard
	result.outfit = outfit
	result.hat = hat
	result.face = face
	return result


## Texto único del aspecto: sirve de clave para la caché de texturas.
func key() -> String:
	return "%d|%s|%s|%s|%s|%s|%s|%s|%s" % [skin, eyes_style, eyes_color, hair_style, hair_color, beard, outfit, hat, face]


func to_dict() -> Dictionary:
	return {
		"skin": skin, "eyes_style": eyes_style, "eyes_color": eyes_color,
		"hair_style": hair_style, "hair_color": hair_color, "beard": beard,
		"outfit": outfit, "hat": hat, "face": face,
	}


## Crea un aspecto desde datos guardados. Lo que no sea válido vuelve al valor por defecto,
## así una partida vieja o dañada nunca rompe al personaje.
static func from_dict(data: Dictionary) -> CharacterLook:
	var result := CharacterLook.new()
	result.skin = clampi(int(data.get("skin", 1)), 1, CharacterCatalog.SKIN_COUNT)
	result.eyes_style = _pick(data, "eyes_style", CharacterCatalog.EYE_STYLES, result.eyes_style)
	result.eyes_color = _pick(data, "eyes_color", CharacterCatalog.EYE_COLORS, result.eyes_color)
	result.hair_style = _pick(data, "hair_style", CharacterCatalog.HAIR_STYLES, result.hair_style)
	result.hair_color = _pick(data, "hair_color", CharacterCatalog.HAIR_COLORS, result.hair_color)
	result.beard = _pick(data, "beard", CharacterCatalog.BEARDS, result.beard)
	for slot in ["outfit", "hat", "face"]:
		var id := String(data.get(slot, ""))
		if CharacterCatalog.slot_of(id) == slot:
			result.set(slot, id)
	return result


static func _pick(data: Dictionary, field: String, options: Array, fallback: String) -> String:
	var value := String(data.get(field, fallback))
	for option in options:
		if String((option as Array)[0]) == value:
			return value
	return fallback
