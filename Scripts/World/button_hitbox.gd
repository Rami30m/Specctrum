extends StaticBody2D
## Solid part of a PuzzleButton that pebbles can hit (pebbles ignore Area2Ds).
## Forwards the hit to the parent button.

func on_pebble_hit(pebble):
	get_parent().on_pebble_hit(pebble)
