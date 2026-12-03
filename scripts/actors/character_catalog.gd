class_name CharacterCatalog
extends RefCounted
## Catálogo de piezas del personaje y compositor de sprites.
##
## El pack de arte trae cada pieza (piel, ojos, pelo, ropa, sombreros...) como una capa
## transparente. Aquí se apilan las capas de un CharacterLook en una sola hoja con el mismo
## formato que ActorFrames (idle 4x3, walk 6x3) y se guarda en caché.
##
## Capas: asset_pack/Character/Layers/{idle,walk}/<id>.png
## (se generan con tools/character/preparar_capas.py).
##
## Para añadir una prenda nueva: copia su capa a Layers con el nombre del id y añade una
## entrada en ITEMS. "price": 0 = atuendo inicial (siempre disponible); más de 0 = se compra
## en la tienda (ver ShopMenu y Wardrobe).

const LAYER_DIR := "res://asset_pack/Character/Layers/"
const SKIN_COUNT := 4
const IDLE_SIZE := Vector2i(128, 96)
const WALK_SIZE := Vector2i(192, 96)

# Opciones del cuerpo: [valor, nombre que se muestra]. Son gratis: se eligen al crear el personaje.
const EYE_STYLES := [["male", "Estilo A"], ["female", "Estilo B"]]
const EYE_COLORS := [["black", "Negros"], ["blue", "Azules"], ["brown", "Marrones"], ["green", "Verdes"]]
const HAIR_STYLES := [
	["josh", "Corto"], ["standard", "Clásico"], ["sebastian", "Despeinado"], ["lyria", "Ondulado"],
	["silvermist", "Largo"], ["fawn", "Moño alto"], ["iridessa", "Moño bajo"],
]
const HAIR_COLORS := [["black", "Negro"], ["blonde", "Rubio"], ["brown", "Castaño"], ["ginger", "Pelirrojo"]]
const BEARDS := [["none", "Sin barba"], ["black", "Negra"], ["blonde", "Rubia"], ["brown", "Castaña"], ["ginger", "Pelirroja"]]
const SKINS := [[1, "Tono 1"], [2, "Tono 2"], [3, "Tono 3"], [4, "Tono 4"]]

const SLOT_OUTFIT := "outfit"
const SLOT_HAT := "hat"
const SLOT_FACE := "face"
const SLOT_NAMES := {"outfit": "Ropa", "hat": "Sombreros", "face": "Rostro"}

## Prendas. El id es también el nombre del archivo de capa (salvo face_elf, que usa la
## capa de orejas del tono de piel del personaje).
const ITEMS := {
	"outfit_blue": {"slot": "outfit", "name": "Overol azul", "price": 0},
	"outfit_green": {"slot": "outfit", "name": "Overol verde", "price": 0},
	"outfit_red": {"slot": "outfit", "name": "Overol rojo", "price": 0},
	"outfit_pink": {"slot": "outfit", "name": "Overol rosa", "price": 60},
	"outfit_purple": {"slot": "outfit", "name": "Overol morado", "price": 60},

	"hat_straw": {"slot": "hat", "name": "Sombrero de paja", "price": 0},
	"hat_bow_blue": {"slot": "hat", "name": "Moño azul", "price": 35},
	"hat_bow_green": {"slot": "hat", "name": "Moño verde", "price": 35},
	"hat_bow_pink": {"slot": "hat", "name": "Moño rosa", "price": 35},
	"hat_bow_purple": {"slot": "hat", "name": "Moño morado", "price": 35},
	"hat_bow_red": {"slot": "hat", "name": "Moño rojo", "price": 35},
	"hat_beret": {"slot": "hat", "name": "Boina", "price": 45},
	"hat_cook": {"slot": "hat", "name": "Gorro de cocinero", "price": 70},
	"hat_frog": {"slot": "hat", "name": "Gorro de rana", "price": 85},
	"hat_chicken": {"slot": "hat", "name": "Gorro de gallina", "price": 85},
	"hat_cow": {"slot": "hat", "name": "Gorro de vaca", "price": 85},
	"hat_santa": {"slot": "hat", "name": "Gorro navideño", "price": 90},
	"hat_deer": {"slot": "hat", "name": "Cornamenta de ciervo", "price": 95},
	"hat_leprechaun": {"slot": "hat", "name": "Sombrero de duende", "price": 100},
	"hat_pirate": {"slot": "hat", "name": "Sombrero pirata", "price": 110},
	"hat_wizard": {"slot": "hat", "name": "Sombrero de mago", "price": 120},

	"face_eyepatch": {"slot": "face", "name": "Parche de pirata", "price": 50},
	"face_elf": {"slot": "face", "name": "Orejas de elfo", "price": 55},
}

static var _layer_cache: Dictionary = {}
static var _texture_cache: Dictionary = {}
static var _frames_cache: Dictionary = {}


# -----------------------------------------------------------------------------
# Consulta del catálogo
# -----------------------------------------------------------------------------

static func exists(id: String) -> bool:
	return ITEMS.has(id)


## "outfit", "hat", "face" o "" si el id no existe.
static func slot_of(id: String) -> String:
	if not ITEMS.has(id):
		return ""
	return String((ITEMS[id] as Dictionary)["slot"])


static func item_name(id: String) -> String:
	if id.is_empty():
		return "Ninguno"
	if not ITEMS.has(id):
		return id
	return String((ITEMS[id] as Dictionary)["name"])


static func item_price(id: String) -> int:
	if not ITEMS.has(id):
		return 0
	return int((ITEMS[id] as Dictionary)["price"])


static func is_starter(id: String) -> bool:
	return ITEMS.has(id) and item_price(id) <= 0


## Ids de una ranura, en el orden del catálogo.
static func items_in_slot(slot: String) -> Array[String]:
	var result: Array[String] = []
	for id in ITEMS:
		if slot_of(String(id)) == slot:
			result.append(String(id))
	return result


# -----------------------------------------------------------------------------
# Composición
# -----------------------------------------------------------------------------

## Capas de un aspecto, de abajo arriba.
static func layer_names(look: CharacterLook) -> Array[String]:
	var names: Array[String] = []
	names.append("skin_%d" % clampi(look.skin, 1, SKIN_COUNT))
	names.append("eyes_%s_%s" % [look.eyes_style, look.eyes_color])
	if CharacterCatalog.exists(look.outfit):
		names.append(look.outfit)
	if look.beard != "none":
		names.append("beard_" + look.beard)
	names.append("hair_%s_%s" % [look.hair_style, look.hair_color])
	if look.face == "face_elf":
		names.append("ears_%d" % clampi(look.skin, 1, SKIN_COUNT))
	elif look.face == "face_eyepatch":
		names.append("face_eyepatch")
	if CharacterCatalog.exists(look.hat):
		names.append(look.hat)
	return names


## Hoja de sprites del aspecto: anim = "idle" o "walk".
static func texture_for(look: CharacterLook, anim: String) -> Texture2D:
	var key := look.key() + "#" + anim
	if _texture_cache.has(key):
		return _texture_cache[key]
	var size := IDLE_SIZE if anim == "idle" else WALK_SIZE
	var sheet := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for layer_name in layer_names(look):
		var layer := _layer_image(anim, layer_name)
		if layer == null:
			continue
		sheet.blend_rect(layer, Rect2i(Vector2i.ZERO, layer.get_size()), Vector2i.ZERO)
	var texture := ImageTexture.create_from_image(sheet)
	_texture_cache[key] = texture
	return texture


## Animaciones listas para un AnimatedSprite2D (idle_/walk_ + down/up/side).
static func frames_for(look: CharacterLook) -> SpriteFrames:
	if look == null:
		return ActorFrames.build()
	var key := look.key()
	if _frames_cache.has(key):
		return _frames_cache[key]
	var frames := ActorFrames.build_from(texture_for(look, "idle"), texture_for(look, "walk"))
	_frames_cache[key] = frames
	return frames


static func _layer_image(anim: String, layer_name: String) -> Image:
	var path := "%s%s/%s.png" % [LAYER_DIR, anim, layer_name]
	if _layer_cache.has(path):
		return _layer_cache[path]
	var texture := load(path) as Texture2D
	if texture == null:
		push_warning("Falta la capa de personaje: %s" % path)
		_layer_cache[path] = null
		return null
	var image := texture.get_image()
	if image == null:
		_layer_cache[path] = null
		return null
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	_layer_cache[path] = image
	return image
