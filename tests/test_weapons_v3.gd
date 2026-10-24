class_name TestWeaponsV3
extends RefCounted

## v3 arsenal: data/weapons.json drives all six weapons; each has its role
## (combo length, reach, parry window, heavy special), the swap manager maps
## ids <-> WeaponType, and the Fault Line floor scan finds the hero's platform.

func run() -> Array[String]:
	var failures: Array[String] = []

	var ids: PackedStringArray = WeaponSwapManager.WEAPON_IDS
	if ids.size() != 6:
		failures.append("expected 6 weapon ids, got %d" % ids.size())
	for id in ids:
		if WeaponData.info(id).is_empty() or str(WeaponData.info(id).get("name", "")) == "":
			failures.append("weapons.json missing '%s'" % id)

	# Combo lengths
	var expect_len: Dictionary = {"katana": 3, "naginata": 2, "kunai": 4, "kusarigama": 3, "odachi": 2, "war_fan": 2}
	for id in expect_len:
		if WeaponData.combo_length(id) != int(expect_len[id]):
			failures.append("%s combo length %d != %d" % [id, WeaponData.combo_length(id), expect_len[id]])

	# Roles
	if WeaponData.combo_attack("kusarigama", 0).reach < 60.0:
		failures.append("kusarigama should be mid-range (>= 60 px)")
	if WeaponData.combo_attack("kusarigama", 2).slash_arc_style != &"both_sides":
		failures.append("kusarigama whirl should hit both sides")
	if WeaponData.combo_attack("odachi", 1).poise_damage < 60.0:
		failures.append("odachi should be the poise breaker")
	if WeaponData.parry_window("war_fan") <= WeaponData.parry_window("katana"):
		failures.append("war fan parry window must be wider than the katana's")
	if WeaponData.combo_attack("kunai", 0).noise_radius > 40.0:
		failures.append("kunai light strikes should be near-silent (<= 40 px)")
	if WeaponData.combo_attack("war_fan", 0).knockback_force < 300.0:
		failures.append("war fan gusts should shove hard (>= 300)")

	var specials: Dictionary = {"kunai": "kunai_throw", "kusarigama": "chain_throw", "odachi": "fault_line", "war_fan": "gale", "katana": ""}
	for id in specials:
		if WeaponData.heavy_special(id) != str(specials[id]):
			failures.append("%s heavy special '%s' != '%s'" % [id, WeaponData.heavy_special(id), specials[id]])

	# Katana stays exactly as tuned before v3 (feel parity).
	var k3: AttackData = WeaponData.combo_attack("katana", 2)
	if k3.damage != 2 or k3.startup_frames != 9 or not is_equal_approx(k3.poise_damage, 30.0):
		failures.append("katana slash 3 frame data changed")

	# Swap manager id mapping + set_weapon_id
	var mgr := WeaponSwapManager.new()
	mgr.unlocked_weapons.append(WeaponSwapManager.WeaponType.WAR_FAN)
	mgr.set_weapon_id("war_fan")
	if mgr.get_weapon_id() != "war_fan" or WeaponSwapManager.get_weapon_name(mgr.current_weapon) != &"War Fan":
		failures.append("set_weapon_id('war_fan') failed, got %s" % mgr.get_weapon_id())
	mgr.set_weapon_id("odachi")   # not unlocked in this manager: unlocks into the cycle
	if mgr.get_weapon_id() != "odachi":
		failures.append("set_weapon_id should add a newly found weapon to the cycle")
	mgr.free()

	# Assassination cone: Kunai's 90 deg rear cone accepts what the 60 deg one rejects.
	var hero := Node2D.new()
	var guard := Node2D.new()
	guard.set("facing", 1)
	guard.set_meta(&"facing", 1)
	guard.position = Vector2(0, 0)
	hero.position = Vector2(-20, -14)  # behind, about 35 deg off the rear axis
	if AssassinationSystem.can_assassinate(hero, guard):
		failures.append("default 60 deg cone should reject a 35 deg approach")
	if not AssassinationSystem.can_assassinate(hero, guard, 90.0):
		failures.append("kunai 90 deg cone should accept a 35 deg approach")
	hero.free()
	guard.free()
	return failures
