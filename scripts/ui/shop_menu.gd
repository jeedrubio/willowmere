class_name ShopMenu
extends Control
## Tienda de ropa y accesorios (Dalia, en la Tienda General). Al elegir una prenda el
## personaje se la prueba en la vista previa; comprarla gasta monedas y se la pone.
## Los atuendos iniciales no se venden: ya son del jugador (ver CharacterCatalog.ITEMS).

signal closed
signal purchased(item_id: String)

const SLOTS := [CharacterCatalog.SLOT_OUTFIT, CharacterCatalog.SLOT_HAT, CharacterCatalog.SLOT_FACE]

var _wardrobe: Wardrobe
var _inventory: Inventory
var _keeper_name := ""
var _greeting := ""
var _slot := CharacterCatalog.SLOT_OUTFIT
var _selected := ""
var _try_look: CharacterLook
var _preview: CharacterPreview
var _list_box: VBoxContainer
var _tab_buttons: Dictionary = {}
var _coins_label: Label
var _detail_name: Label
var _detail_price: Label
var _action_button: Button
var _message: Label


func setup(wardrobe: Wardrobe, inventory: Inventory, keeper_name: String, greeting: String) -> void:
	_wardrobe = wardrobe
	_inventory = inventory
	_keeper_name = keeper_name
	_greeting = greeting
	_try_look = wardrobe.look.copy()


func _ready() -> void:
	var parts := UiKit.build_modal(self, 800, 60)
	var content: VBoxContainer = parts["content"]
	(parts["shade"] as ColorRect).gui_input.connect(_on_shade_input)

	var header := UiKit.modal_header("Tienda General", "ROPA Y ACCESORIOS", closed.emit)
	_coins_label = UiKit.label("", 15, UiKit.INK_ACCENT)
	_coins_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_coins_label)
	header.move_child(_coins_label, header.get_child_count() - 2)
	content.add_child(header)
	content.add_child(UiKit.wrapped_label("%s: %s" % [_keeper_name, _greeting], 13, UiKit.INK_SOFT, 720))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	content.add_child(body)

	# Izquierda: personaje probándose la prenda.
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	_preview = CharacterPreview.new()
	left.add_child(_preview)
	var turn_row := HBoxContainer.new()
	turn_row.add_theme_constant_override("separation", 8)
	left.add_child(turn_row)
	var turn_left := UiKit.ghost_button("<", 16)
	turn_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	turn_left.pressed.connect(_preview.turn.bind(-1))
	turn_row.add_child(turn_left)
	var turn_right := UiKit.ghost_button(">", 16)
	turn_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	turn_right.pressed.connect(_preview.turn.bind(1))
	turn_row.add_child(turn_right)

	# Derecha: pestañas, lista y detalle de la prenda elegida.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	for slot in SLOTS:
		var button := UiKit.ghost_button(String(CharacterCatalog.SLOT_NAMES[slot]), 14)
		button.custom_minimum_size = Vector2(0, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_slot.bind(String(slot)))
		tabs.add_child(button)
		_tab_buttons[slot] = button

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(450, 190)
	right.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_list_box)

	right.add_child(UiKit.divider())
	_detail_name = UiKit.label("", 16, UiKit.INK)
	right.add_child(_detail_name)
	_detail_price = UiKit.label("", 13, UiKit.INK_SOFT)
	right.add_child(_detail_price)
	_action_button = UiKit.primary_button("", 15)
	_action_button.custom_minimum_size = Vector2(0, 44)
	_action_button.pressed.connect(_on_action)
	right.add_child(_action_button)
	_message = UiKit.label("", 12, UiKit.INK_FAINT)
	right.add_child(_message)

	_inventory.changed.connect(_refresh_coins)
	_refresh_coins()
	_select_slot(CharacterCatalog.SLOT_OUTFIT)
	UiKit.fade_in(self)


func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		closed.emit()


func _refresh_coins() -> void:
	if is_instance_valid(_coins_label):
		_coins_label.text = "MONEDAS  %d" % _inventory.coins


func _select_slot(slot: String) -> void:
	_slot = slot
	for id in _tab_buttons:
		UiKit.set_variant(_tab_buttons[id], "primary" if id == slot else "default")
	# Al cambiar de pestaña se vuelve a lo que lleva puesto el jugador.
	_try_look = _wardrobe.look.copy()
	_selected = ""
	_rebuild_list()


func _rebuild_list() -> void:
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()
	for id in CharacterCatalog.items_in_slot(_slot):
		# Los atuendos iniciales ya son del jugador y no se venden.
		if CharacterCatalog.is_starter(id):
			continue
		_list_box.add_child(_item_row(id))
	_preview.set_look(_try_look)
	_refresh_detail()


func _item_row(id: String) -> Button:
	var owned := _wardrobe.owns(id)
	var price_text := "tuyo" if owned else "%d monedas" % CharacterCatalog.item_price(id)
	var button := UiKit.ghost_button("%s  ·  %s" % [CharacterCatalog.item_name(id), price_text], 14)
	button.custom_minimum_size = Vector2(0, 40)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if id == _selected:
		UiKit.set_variant(button, "primary")
	button.pressed.connect(_select_item.bind(id))
	return button


func _select_item(id: String) -> void:
	_selected = id
	_try_look = _wardrobe.look.copy()
	_try_look.set(_slot, id)
	_message.text = ""
	UiKit.play_sfx("ui_click")
	_rebuild_list.call_deferred()


func _refresh_detail() -> void:
	if _selected.is_empty():
		_detail_name.text = "Elige una prenda para probártela"
		_detail_price.text = ""
		_action_button.visible = false
		return
	_action_button.visible = true
	_detail_name.text = CharacterCatalog.item_name(_selected)
	var price := CharacterCatalog.item_price(_selected)
	if _wardrobe.owns(_selected):
		var worn := String(_wardrobe.look.get(_slot)) == _selected
		_detail_price.text = "Ya la tienes" + ("  ·  la llevas puesta" if worn else "")
		_action_button.text = "Quitármela" if worn and _slot != CharacterCatalog.SLOT_OUTFIT else "Ponérmela"
		_action_button.disabled = worn and _slot == CharacterCatalog.SLOT_OUTFIT
	else:
		_detail_price.text = "Precio: %d monedas" % price
		_action_button.text = "Comprar y ponérmela  (%d)" % price
		_action_button.disabled = false


func _on_action() -> void:
	if _selected.is_empty():
		return
	if _wardrobe.owns(_selected):
		var worn := String(_wardrobe.look.get(_slot)) == _selected
		if worn and _slot != CharacterCatalog.SLOT_OUTFIT:
			_wardrobe.unequip(_slot)
			_try_look = _wardrobe.look.copy()
		else:
			_wardrobe.equip(_selected)
		UiKit.play_sfx("ui_confirm")
		_rebuild_list.call_deferred()
		return
	var result := _wardrobe.buy(_selected, _inventory)
	match result:
		"ok":
			_wardrobe.equip(_selected)
			UiKit.play_sfx("coin")
			_message.text = "¡Gracias por tu compra!"
			_message.add_theme_color_override("font_color", UiKit.INK_GOOD)
			purchased.emit(_selected)
			_rebuild_list.call_deferred()
		"funds":
			UiKit.play_sfx("error")
			var missing := CharacterCatalog.item_price(_selected) - _inventory.coins
			_message.text = "Te faltan %d monedas. Las misiones del pueblo dan recompensa." % missing
			_message.add_theme_color_override("font_color", UiKit.INK_BAD)
		_:
			UiKit.play_sfx("error")
