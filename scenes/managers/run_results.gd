extends Node

## Puente entre GameScene y las pantallas de Game Over / Victoria.
## Un Resource no sobrevive el cambio de escena por sí solo, así
## que GameManager escribe acá justo antes de cambiar de escena.
var depth_reached: float = 0.0
var gold_collected: int = 0
var max_combo: int = 0
