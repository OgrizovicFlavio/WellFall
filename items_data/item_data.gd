extends Resource
class_name ItemData

# Clase base de los ítems. Las subclases sobreescriben apply()/is_available().

@export var item_name: String = ""
@export var price: int = 0
@export var icon: Texture2D

func apply(_player: CharacterBody2D) -> void:
	pass

# Por defecto siempre comprable (corazón y bomba). La espada lo sobreescribe.
func is_available(_player: CharacterBody2D) -> bool:
	return true
