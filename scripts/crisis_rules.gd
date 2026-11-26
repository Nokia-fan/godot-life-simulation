class_name CrisisRules
extends RefCounted


static func can_eat_raw_human(actor: Dictionary) -> bool:
	if str(actor.get("life_state", "")) != "alive":
		return false
	if TraitRules.effect(actor, "internal", "human_flesh_tolerance") > 0:
		return int(actor["hunger"]) >= 60
	return int(actor["energy_reserve"]) <= 12 and int(actor["hunger"]) >= 90 and int(actor["stress"]) >= 60


static func raw_human_mood(actor: Dictionary) -> int:
	if str(actor.get("species", "")) != "人类":
		return 0
	return -25 + TraitRules.effect(actor, "internal", "human_flesh_mood_bonus")


static func raw_human_stress(actor: Dictionary) -> int:
	if str(actor.get("species", "")) != "人类":
		return 0
	return 0 if TraitRules.effect(actor, "internal", "human_flesh_tolerance") > 0 else 10


static func considers_harming_other(actor: Dictionary, target: Dictionary) -> bool:
	return str(target.get("life_state", "")) == "alive" and int(actor["energy_reserve"]) <= 4 and int(actor["stress"]) >= 85
