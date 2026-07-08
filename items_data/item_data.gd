extends Resource
class_name ItemData

# Clase base para los ítems.
# Sobreescribe apply()/is_available().

@export var item_name: String = ""
@export var price: int = 0
@export var icon: Texture2D

func apply(_player: CharacterBody2D) -> void:
	pass

# Por defecto siempre se puede comprar (corazón y bomba).
# La espada sobreescribe para bloquear la recompra.
func is_available(_player: CharacterBody2D) -> bool:
	return true
