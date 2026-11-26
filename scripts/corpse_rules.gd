class_name CorpseRules
extends RefCounted

const PARTS: Array[String] = ["左臂", "右臂", "左腿", "右腿", "躯干"]


static func part_yield(part_name: String, corpse: Dictionary) -> int:
	var amount: int = 2 if part_name in ["左腿", "右腿", "躯干"] else 1
	return amount + (TraitRules.effect(corpse, "external", "meat_bonus") if part_name == "躯干" else 0)


static func damage_level(corpse: Dictionary) -> int:
	return PARTS.size() - (corpse.get("remaining_parts", PARTS) as Array).size()


static func fear_score(observer: Dictionary, corpse: Dictionary) -> int:
	if str(corpse.get("life_state", "")) != "dead":
		return 0
	var score: int = 4 + damage_level(corpse) * 8
	if int(observer.get("affinity", 0)) >= 60:
		score += 4
	return maxi(0, score - TraitRules.effect(observer, "internal", "fear_resistance"))


static func interaction_mood(actor: Dictionary, corpse: Dictionary, action_id: String) -> int:
	var change: int = 0
	if int(actor.get("affinity", 0)) >= 50:
		change = 1 if action_id == "speak" else 2
	elif action_id != "speak":
		change = -1
	change += TraitRules.effect(corpse, "internal", "social_mood_bonus")
	return change
