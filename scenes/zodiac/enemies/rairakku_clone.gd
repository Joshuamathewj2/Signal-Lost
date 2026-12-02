class_name RairakkuClone
extends EnemyBase

## A shadow clone of Rairakku (Zodiac Ch I): the same body and art on 2 HP, and no
## eye glint - that is the only tell. Clones come out of the split already hunting
## the hero and dissolve when the real Oni falls (BossRairakku._on_died).


func _ready() -> void:
	super._ready()
	add_to_group(&"rairakku_clones")
	_hunt.call_deferred()


func _hunt() -> void:
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null
	if hero != null and not (Zodiac != null and Zodiac.hero_hidden()):
		alert_to(hero.global_position)
