extends Node
## Rebuilds assets/characters/*.scn after a change in AvatarDefs:
##   godot --headless --path . res://tests/bake.tscn

func _ready() -> void:
	await get_tree().process_frame
	for d in AvatarDefs.HEROES + AvatarDefs.GOONS + AvatarDefs.HOSTAGES:
		var err := CastBaker.bake(d)
		if err:
			push_error("%s: %s" % [d.id, error_string(err)])
	get_tree().quit()
