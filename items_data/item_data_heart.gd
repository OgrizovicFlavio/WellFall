extends ItemData
class_name ItemDataHeart

func apply(player: CharacterBody2D) -> void:
	player.add_heart()
