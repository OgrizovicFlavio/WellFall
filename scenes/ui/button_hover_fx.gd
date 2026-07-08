extends Button

## Sin sonido ni sprite de hover propio, el único feedback de que un
## botón está "vivo" es este rebote de escala al pasar el mouse, más
## un achique al presionar (además del tinte que ya pone el StyleBox
## de pressed) — refuerza la sensación de "se hunde y vuelve".
const HOVER_SCALE := Vector2(1.06, 1.06)
const PRESS_SCALE := Vector2(0.95, 0.95)
const TWEEN_TIME := 0.12

## Para saber a qué escala volver al soltar: si el mouse se fue
## mientras estaba presionado, vuelve a 1.0 en vez de a HOVER_SCALE.
var _is_hovering: bool = false


func _ready() -> void:
	pivot_offset = size / 2.0
	resized.connect(func(): pivot_offset = size / 2.0)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(func(): _animate_scale(PRESS_SCALE))
	button_up.connect(func(): _animate_scale(HOVER_SCALE if _is_hovering else Vector2.ONE))


func _on_mouse_entered() -> void:
	_is_hovering = true
	_animate_scale(HOVER_SCALE)


func _on_mouse_exited() -> void:
	_is_hovering = false
	_animate_scale(Vector2.ONE)


func _animate_scale(target: Vector2) -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", target, TWEEN_TIME).set_trans(Tween.TRANS_BACK)
