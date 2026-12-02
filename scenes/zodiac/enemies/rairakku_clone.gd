class_name RairakkuClone
extends EnemyBase

## A shadow clone of Rairakku (Zodiac Ch I): the same body and art on 2 HP, and no
## eye glint - that is the only tell. Clones come out of the split already hunting
## the hero and dissolve when the real Oni falls (BossRairakku._on_died).


func _ready() -> void:
	super._ready()
	add_to_group(&"rairakku_clones")
	if awareness != null and awareness.has_method("on_spotted"):
		awareness.call_deferred("on_spotted")
