extends Node

# Canal global de eventos para sistemas que no se conocen entre sí:
# el Player no tiene referencia directa a las balas ni a los enemigos
# que spawnea el ChunkSpawner. Las señales solo se emiten/conectan desde
# otros scripts, por eso el analizador las marca como "no usadas".

## Muerte de cualquier enemigo (por stomp o por bala). El Player la usa
## para la cadena de combo.
@warning_ignore("unused_signal")
signal enemy_defeated

## Muerte del enemigo final. El GameManager dispara con esto la victoria.
@warning_ignore("unused_signal")
signal boss_defeated

## Golpe que hiere al jefe sin matarlo. Sin esto el combo quedaría parado
## toda la pelea salvo por el golpe final (el jefe tiene demasiada vida).
@warning_ignore("unused_signal")
signal boss_hit

## El jugador tocó una moneda. El GameManager lleva la cuenta del oro.
@warning_ignore("unused_signal")
signal coin_collected(amount: int)

## El jugador entró a la puerta de la tienda. El GameManager pausa el
## juego y abre la escena de tienda.
@warning_ignore("unused_signal")
signal shop_entered
