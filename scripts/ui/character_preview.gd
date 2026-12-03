class_name CharacterPreview
extends Control
## Muestra al personaje en grande dentro de un recuadro, con su animación de reposo.
## turn() lo gira (de frente, de lado, de espalda). Lo usan el armario y la tienda.

const SPRITE_SCALE := 5.0
const FACINGS := ["down", "side", "up"]

var _sprite: AnimatedSprite2D
var _look: CharacterLook = null
var _facing_index := 0


func _init() -> void:
	custom_minimum_size = Vector2(190, 230)


func _ready() -> void:
	var back := Panel.new()
	UiKit.full_rect(back)
	back.add_theme_stylebox_override("panel", UiKit.inset_style())
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)

	_sprite = AnimatedSprite2D.new()
	_sprite.scale = Vector2.ONE * SPRITE_SCALE
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	resized.connect(_center_sprite)
	_center_sprite()
	_apply()


func set_look(look: CharacterLook) -> void:
	_look = look
	_apply()


## Gira al personaje: direction = 1 (siguiente) o -1 (anterior).
func turn(direction: int) -> void:
	_facing_index = posmod(_facing_index + direction, FACINGS.size())
	_apply()


func _center_sprite() -> void:
	if is_instance_valid(_sprite):
		_sprite.position = size / 2.0 + Vector2(0, 6)


func _apply() -> void:
	if _sprite == null or _look == null:
		return
	_sprite.sprite_frames = CharacterCatalog.frames_for(_look)
	_sprite.play("idle_" + String(FACINGS[_facing_index]))
