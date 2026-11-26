class_name BodyRules
extends RefCounted


static func check(actor: Dictionary, action_id: String) -> String:
	match action_id:
		"stand", "walk":
			if TraitRules.effect(actor, "external", "foot_count") == 0 and TraitRules.effect(actor, "external", "alternate_support") == 0:
				return "缺少可用的足或替代支撑"
		"grasp", "embrace":
			if TraitRules.effect(actor, "external", "hand_count") == 0 and TraitRules.effect(actor, "external", "alternate_grasp") == 0:
				return "缺少可用的手或其他抓握结构"
		"oral_eat", "kiss":
			if TraitRules.effect(actor, "external", "oral") == 0:
				return "口部不可用，不能完成这个动作"
		"speak":
			if TraitRules.effect(actor, "external", "voice") == 0:
				return "缺少可用的发声结构"
	return ""


static func food_enjoyment(actor: Dictionary, food: ItemDefinition) -> int:
	var result: int = food.base_enjoyment
	var preferences: Dictionary = actor.get("food_preferences", {})
	for tag in food.taste_tags:
		result += int(preferences.get(tag, 0))
		result += TraitRules.effect(actor, "internal", "taste:%s" % tag)
	for tag in food.ingredient_tags:
		result += int(preferences.get(tag, 0))
		result += TraitRules.effect(actor, "internal", "taste:%s" % tag)
	return result
