class_name CustomizeMenu
extends Control
## Modo de personalización del personaje. Dos usos:
##   - creation = true: al empezar una partida nueva ("Crea tu personaje").
##   - creation = false: el armario, desde el menú de pausa o con la tecla C.
##
## Cuerpo (piel, ojos, pelo, barba): todo gratis. Ropa y accesorios: solo se pueden poner los
## que el jugador posee (los atuendos iniciales); el resto aparece bloqueado y se compra en la
## tienda (ver ShopMenu). Los cambios se aplican al instante en Wardrobe.

signal closed

const TABS := [["body", "Cuerpo"], ["outfit", "Ropa"], ["head", "Accesorios"]]
## Opciones del cuerpo: [campo de CharacterLook, título, opciones de CharacterCatalog].
const BODY_ROWS := [
	["skin", "Piel", CharacterCatalog.SKINS],
	["eyes_style", "Ojos", CharacterCatalog.EYE_STYLES],
	["eyes_color", "Color de ojos", CharacterCatalog.EYE_COLORS],
	["hair_style", "Peinado", CharacterCatalog.HAIR_STYLES],
	["hair_color", "Color de pelo", CharacterCatalog.HAIR_COLORS],
	["beard", "Barba", CharacterCatalog.BEARDS],
]

var _wardrobe: Wardrobe
var _creation := false
var _tab := "body"
var _preview: CharacterPreview
var _tab_box: VBoxContainer
var _tab_buttons: Dictionary = {}
var _value_labels: Dictionary = {}


func setup(wardrobe: Wardrobe, creation: bool) -> void:
	_wardrobe = wardrobe
	_creation = creation


func _ready() -> void:
	var parts := UiKit.build_modal(self, 780, 60)
	var content: VBoxContainer = parts["content"]
	(parts["shade"] as ColorRect).gui_input.connect(_on_shade_input)

	var title := "Crea tu personaje" if _creation else "Armario"
	var subtitle := "ASÍ TE VERÁN EN WILLOWMERE" if _creation else "PERSONALIZA TU ASPECTO"
	content.add_child(UiKit.modal_header(title, subtitle, Callable() if _creation else closed.emit))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	content.add_child(body)

	# Izquierda: vista previa y botones para girar.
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
	left.add_child(UiKit.label("GIRAR", 11, UiKit.INK_FAINT))

	# Derecha: pestañas y su contenido.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	for entry in TABS:
		var tab_id := String(entry[0])
		var button := UiKit.ghost_button(String(entry[1]), 14)
		button.custom_minimum_size = Vector2(0, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_select_tab.bind(tab_id))
		tabs.add_child(button)
		_tab_buttons[tab_id] = button
	right.add_child(UiKit.divider())
	_tab_box = VBoxContainer.new()
	_tab_box.custom_minimum_size = Vector2(430, 300)
	_tab_box.add_theme_constant_override("separation", 8)
	right.add_child(_tab_box)

	content.add_child(UiKit.divider())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	content.add_child(footer)
	var hint := UiKit.label("C / ESC  CERRAR", 11, UiKit.INK_FAINT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(hint)
	var done := UiKit.primary_button("Empezar" if _creation else "Listo", 16)
	done.custom_minimum_size = Vector2(160, 46)
	done.pressed.connect(closed.emit)
	footer.add_child(done)

	_wardrobe.changed.connect(_on_wardrobe_changed)
	_preview.set_look(_wardrobe.look)
	_select_tab("body")
	UiKit.fade_in(self)


func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _creation:
		closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.CUSTOMIZE):
		get_viewport().set_input_as_handled()
		closed.emit()


func _on_wardrobe_changed() -> void:
	_preview.set_look(_wardrobe.look)


func _select_tab(tab_id: String) -> void:
	_tab = tab_id
	for id in _tab_buttons:
		UiKit.set_variant(_tab_buttons[id], "primary" if id == tab_id else "default")
	_rebuild_tab()


func _rebuild_tab() -> void:
	for child in _tab_box.get_children():
		_tab_box.remove_child(child)
		child.queue_free()
	_value_labels.clear()
	match _tab:
		"body":
			_build_body_tab()
		"outfit":
			_build_items_tab([CharacterCatalog.SLOT_OUTFIT], false)
		"head":
			_build_items_tab([CharacterCatalog.SLOT_HAT, CharacterCatalog.SLOT_FACE], true)


# -----------------------------------------------------------------------------
# Pestaña Cuerpo: selectores con flechas
# -----------------------------------------------------------------------------

func _build_body_tab() -> void:
	for row_data in BODY_ROWS:
		_tab_box.add_child(_selector_row(String(row_data[0]), String(row_data[1]), row_data[2]))
	var note := UiKit.wrapped_label("Estos cambios son gratis y puedes repetirlos cuando quieras.", 12, UiKit.INK_FAINT, 420)
	_tab_box.add_child(note)


func _selector_row(field: String, title: String, options: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 40)
	row.add_theme_constant_override("separation", 8)
	var name_label := UiKit.label(title, 14, UiKit.INK_SOFT)
	name_label.custom_minimum_size = Vector2(130, 0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	var previous := UiKit.ghost_button("<", 14)
	previous.custom_minimum_size = Vector2(44, 40)
	previous.pressed.connect(_step_option.bind(field, options, -1))
	row.add_child(previous)
	var value_label := UiKit.label(_option_name(field, options), 14, UiKit.INK)
	value_label.custom_minimum_size = Vector2(150, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value_label)
	_value_labels[field] = value_label
	var next := UiKit.ghost_button(">", 14)
	next.custom_minimum_size = Vector2(44, 40)
	next.pressed.connect(_step_option.bind(field, options, 1))
	row.add_child(next)
	return row


func _option_index(field: String, options: Array) -> int:
	var current: Variant = _wardrobe.look.get(field)
	for i in options.size():
		if (options[i] as Array)[0] == current:
			return i
	return 0


func _option_name(field: String, options: Array) -> String:
	return String((options[_option_index(field, options)] as Array)[1])


func _step_option(field: String, options: Array, direction: int) -> void:
	var index := posmod(_option_index(field, options) + direction, options.size())
	_wardrobe.set_body_option(field, (options[index] as Array)[0])
	UiKit.play_sfx("ui_click")
	if _value_labels.has(field):
		(_value_labels[field] as Label).text = _option_name(field, options)


# -----------------------------------------------------------------------------
# Pestañas Ropa y Accesorios: prendas; las que no se poseen salen bloqueadas
# -----------------------------------------------------------------------------

func _build_items_tab(slots: Array, allow_none: bool) -> void:
	for slot in slots:
		if slots.size() > 1:
			_tab_box.add_child(UiKit.label(String(CharacterCatalog.SLOT_NAMES[slot]).to_upper(), 11, UiKit.INK_ACCENT))
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(430, 118 if slots.size() > 1 else 250)
		_tab_box.add_child(scroll)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		scroll.add_child(grid)
		if allow_none:
			grid.add_child(_item_button("", String(slot)))
		for id in CharacterCatalog.items_in_slot(String(slot)):
			grid.add_child(_item_button(id, String(slot)))
	_tab_box.add_child(UiKit.wrapped_label("Lo bloqueado se compra en la Tienda General (habla con Dalia).", 12, UiKit.INK_FAINT, 420))


func _item_button(id: String, slot: String) -> Button:
	var owned := _wardrobe.owns(id)
	var worn := String(_wardrobe.look.get(slot)) == id
	var text := CharacterCatalog.item_name(id)
	if not owned:
		text += "  ·  Tienda"
	var button := UiKit.ghost_button(text, 13)
	button.custom_minimum_size = Vector2(0, 40)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = not owned
	if worn:
		UiKit.set_variant(button, "primary")
	button.pressed.connect(_equip_item.bind(id, slot))
	return button


func _equip_item(id: String, slot: String) -> void:
	if id.is_empty():
		_wardrobe.unequip(slot)
	elif not _wardrobe.equip(id):
		UiKit.play_sfx("error")
		return
	UiKit.play_sfx("ui_confirm")
	_rebuild_tab.call_deferred()
