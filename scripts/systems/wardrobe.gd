class_name Wardrobe
extends RefCounted
## Aspecto actual del jugador y prendas que posee. Los atuendos iniciales (precio 0 en
## CharacterCatalog) son siempre suyos; el resto hay que comprarlos en la tienda.
## Main guarda y restaura este estado con la partida (to_dict / load_dict).

signal changed

var look := CharacterLook.new()
## Prendas compradas: id -> true.
var owned: Dictionary = {}


## Vuelve al aspecto inicial y sin compras (partida nueva).
func reset() -> void:
	look = CharacterLook.new()
	owned = {}
	changed.emit()


func owns(id: String) -> bool:
	return id.is_empty() or CharacterCatalog.is_starter(id) or owned.has(id)


## Ponerse una prenda (o quitarse el sombrero/rostro con id vacío). Solo si la posee.
func equip(id: String) -> bool:
	if not id.is_empty() and not owns(id):
		return false
	var slot := CharacterCatalog.slot_of(id)
	if id.is_empty() or slot.is_empty():
		return false
	look.set(slot, id)
	changed.emit()
	return true


## Quita el sombrero o el accesorio de rostro. La ropa no se puede quitar.
func unequip(slot: String) -> void:
	if slot != CharacterCatalog.SLOT_HAT and slot != CharacterCatalog.SLOT_FACE:
		return
	look.set(slot, "")
	changed.emit()


## Cambia una opción del cuerpo (piel, pelo, ojos, barba...). Son gratis.
func set_body_option(field: String, value: Variant) -> void:
	look.set(field, value)
	changed.emit()


## Compra una prenda con las monedas del inventario.
## Devuelve "ok", "owned" (ya la tenía), "funds" (faltan monedas) o "unknown".
func buy(id: String, inventory: Inventory) -> String:
	if not CharacterCatalog.exists(id):
		return "unknown"
	if owns(id):
		return "owned"
	if not inventory.spend_coins(CharacterCatalog.item_price(id)):
		return "funds"
	owned[id] = true
	changed.emit()
	return "ok"


func to_dict() -> Dictionary:
	return {"look": look.to_dict(), "owned": owned.keys()}


## Restaura un estado guardado. Sin datos (partidas antiguas) deja el aspecto inicial.
func load_dict(data: Dictionary) -> void:
	owned = {}
	var saved_owned: Variant = data.get("owned", [])
	if typeof(saved_owned) == TYPE_ARRAY:
		for id in saved_owned:
			if CharacterCatalog.exists(String(id)):
				owned[String(id)] = true
	var saved_look: Variant = data.get("look", {})
	look = CharacterLook.from_dict(saved_look if typeof(saved_look) == TYPE_DICTIONARY else {})
	# Nada de llevar puesta una prenda que no se posee (datos editados a mano).
	for slot in [CharacterCatalog.SLOT_OUTFIT, CharacterCatalog.SLOT_HAT, CharacterCatalog.SLOT_FACE]:
		var worn := String(look.get(slot))
		if not owns(worn):
			look.set(slot, "outfit_blue" if slot == CharacterCatalog.SLOT_OUTFIT else "")
	changed.emit()
