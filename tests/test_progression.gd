class_name TestProgression
extends RefCounted

## v3 Progression: echoes, weapon unlocks, upgrade rules (cost, requirement,
## mutual exclusion), caches, stat-driven awards. Snapshots and restores the
## player's real progression so running the suite never costs them anything.

func run() -> Array[String]:
	var failures: Array[String] = []
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var prog: Node = tree.root.get_node_or_null("Progression") if tree != null else null
	if prog == null:
		failures.append("Progression autoload missing")
		return failures

	var snap: Dictionary = {
		"echoes": prog.echoes, "weapons": prog.weapons.duplicate(), "equipped": prog.equipped,
		"upgrades": prog.upgrades.duplicate(), "caches": prog.caches.duplicate(),
		"stats": prog.stats.duplicate(), "awards": prog.awards.duplicate(),
	}
	prog.reset_progress()

	# Defaults
	if prog.unlocked_weapons() != ["katana", "naginata", "kunai"]:
		failures.append("default weapons should be katana/naginata/kunai, got %s" % str(prog.unlocked_weapons()))
	if prog.upgrade_defs.size() < 10:
		failures.append("expected >= 10 upgrades, got %d" % prog.upgrade_defs.size())
	if prog.award_defs.size() < 16:
		failures.append("expected >= 16 awards, got %d" % prog.award_defs.size())

	# Echoes + first award
	prog.add_echoes(30, "test")
	if prog.echoes != 30:
		failures.append("echoes should be 30, got %d" % prog.echoes)
	if not prog.has_award("first_echo"):
		failures.append("first_echo award should unlock on first echoes")
	if prog.spend_echoes(31):
		failures.append("spending more than the balance must fail")

	# Upgrade rules
	if prog.upgrade_block_reason("snare_chorus") != "needs kusarigama":
		failures.append("snare_chorus should need the kusarigama, got '%s'" % prog.upgrade_block_reason("snare_chorus"))
	if not prog.buy_upgrade("cold_dash"):
		failures.append("cold_dash (15) should be buyable with 30")
	if prog.echoes != 15:
		failures.append("cold_dash should cost 15, balance %d" % prog.echoes)
	if prog.buy_upgrade("cold_dash"):
		failures.append("an owned upgrade must not be bought twice")
	prog.unlock_weapon("kusarigama")
	prog.add_echoes(40)
	if not prog.buy_upgrade("snare_reel"):
		failures.append("snare_reel should be buyable once the kusarigama is unlocked")
	if prog.upgrade_block_reason("snare_chorus").begins_with("excluded") == false:
		failures.append("snare_chorus must be excluded by snare_reel, got '%s'" % prog.upgrade_block_reason("snare_chorus"))

	# Weapons
	if not prog.has_weapon("kusarigama") or prog.unlocked_weapons().size() != 4:
		failures.append("kusarigama unlock should give 4 weapons")
	prog.echoes = 100
	if not prog.buy_weapon("odachi") or prog.echoes != 40:
		failures.append("buying the odachi should cost 60")
	prog.unlock_weapon("war_fan")
	if not prog.has_award("arsenal"):
		failures.append("arsenal award should unlock with all six weapons")

	# Caches are one-shot
	if not prog.take_cache("test:cache") or prog.take_cache("test:cache"):
		failures.append("take_cache must succeed once, then refuse")

	# Stat awards
	for i in 25:
		prog.bump_stat("perfect_parries")
	if not prog.has_award("parry_master"):
		failures.append("parry_master should unlock at 25 perfect parries")

	# Boss + chapter hooks
	prog.on_boss_defeated("curator", 0)
	if not prog.has_award("curator_slain") or not prog.has_award("perfect_stillness"):
		failures.append("flawless Curator should grant curator_slain + perfect_stillness")
	prog.on_chapter_completed({"chapter": 3, "time": 600.0, "deaths": 0, "pulses_loud": 4})
	for a in ["cathedral_cleared", "redline", "deathless", "echo_minimalist"]:
		if not prog.has_award(a):
			failures.append("Chapter III fast flawless quiet clear should grant %s" % a)

	# Persistence round-trip
	prog.load_state()
	if not prog.has_upgrade("snare_reel") or not prog.has_weapon("war_fan"):
		failures.append("progression must survive save/load")

	# Restore the player's real progression.
	prog.echoes = snap["echoes"]
	prog.weapons.assign(snap["weapons"])
	prog.equipped = snap["equipped"]
	prog.upgrades.assign(snap["upgrades"])
	prog.caches.assign(snap["caches"])
	prog.stats = snap["stats"]
	prog.awards = snap["awards"]
	prog.save_state()
	return failures
