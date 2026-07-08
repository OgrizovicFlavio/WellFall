extends Node

# Canal global para eventos que varios sistemas necesitan escuchar
# sin conocerse entre sí (el Player no tiene referencia directa a las
# balas ni a los enemigos que spawnea el ChunkSpawner).

## Se emite cuando muere cualquier enemigo, sin importar si fue por
## stomp o por bala. El Player la usa para la cadena de combo.
## Solo se conecta/emite desde otros scripts, nunca desde este archivo,
## por eso el analizador la marca como "no usada" sin estarlo.
@warning_ignore("unused_signal")
signal enemy_defeated

## Se emite cuando muere el enemigo final. El GameManager la usa
## para disparar la condición de victoria.
@warning_ignore("unused_signal")
signal boss_defeated

## Se emite en cada golpe que le hace daño real al jefe y no lo mata
## (el golpe final ya dispara enemy_defeated por su cuenta). Sin esto,
## el combo queda completamente parado durante toda la pelea salvo
## por el último golpe — el jefe tiene demasiada vida como para que
## solo la muerte cuente. El stomp en la cabeza no la dispara porque
## no pasa por take_damage() para el jefe (0 de daño a propósito).
@warning_ignore("unused_signal")
signal boss_hit

## Se emite cuando el jugador toca una moneda. El GameManager la usa
## para llevar la cuenta del oro (gastable en la tienda).
@warning_ignore("unused_signal")
signal coin_collected(amount: int)

## Se emite cuando el jugador entra a la puerta de la tienda. El
## GameManager la usa para pausar el juego y abrir la escena de tienda.
@warning_ignore("unused_signal")
signal shop_entered
