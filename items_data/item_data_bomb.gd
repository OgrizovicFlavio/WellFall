extends ItemData
class_name ItemDataBomb

func apply(player: CharacterBody2D) -> void:
	player.add_bomb()
