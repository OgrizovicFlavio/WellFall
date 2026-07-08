extends ItemData
class_name ItemDataSword

func apply(player: CharacterBody2D) -> void:
	player.unlock_sword()


func is_available(player: CharacterBody2D) -> bool:
	return not player.has_sword
