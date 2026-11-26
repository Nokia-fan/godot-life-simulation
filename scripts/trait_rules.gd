class_name TraitRules
extends RefCounted

const HANDS: TraitDefinition = preload("res://data/traits/hands.tres")
const FEET: TraitDefinition = preload("res://data/traits/feet.tres")
const MOUTH: TraitDefinition = preload("res://data/traits/mouth.tres")
const VOICE: TraitDefinition = preload("res://data/traits/voice.tres")
const STRONG_BUILD: TraitDefinition = preload("res://data/traits/strong_build.tres")
const DEXTEROUS: TraitDefinition = preload("res://data/traits/dexterous.tres")
const SWEET_TOOTH: TraitDefinition = preload("res://data/traits/sweet_tooth.tres")
const FASTIDIOUS: TraitDefinition = preload("res://data/traits/fastidious.tres")
const SOOTHING: TraitDefinition = preload("res://data/traits/soothing.tres")
const HUMAN_FLESH_TOLERANT: TraitDefinition = preload("res://data/traits/human_flesh_tolerant.tres")
const UNASHAMED: TraitDefinition = preload("res://data/traits/unashamed.tres")
const TALKATIVE: TraitDefinition = preload("res://data/traits/talkative.tres")
const APPEARANCE_CRITICAL: TraitDefinition = preload("res://data/traits/appearance_critical.tres")


static func definition(trait_id: String) -> TraitDefinition:
	match trait_id:
		"双手": return HANDS
		"双足": return FEET
		"口部可用": return MOUTH
		"自然嗓音": return VOICE
		"健壮体格": return STRONG_BUILD
		"灵巧": return DEXTEROUS
		"喜甜": return SWEET_TOOTH
		"洁癖": return FASTIDIOUS
		"安抚气质": return SOOTHING
		"食人倾向": return HUMAN_FLESH_TOLERANT
		"不在乎目光": return UNASHAMED
		"健谈": return TALKATIVE
		"外貌至上": return APPEARANCE_CRITICAL
	return null


static func effect(actor: Dictionary, kind: String, effect_id: String) -> int:
	var total: int = 0
	for trait_id in actor.get("%s_traits" % kind, []):
		var trait_data: TraitDefinition = definition(str(trait_id))
		if trait_data != null and trait_data.kind == kind:
			total += int(trait_data.effects.get(effect_id, 0))
	return total


static func set_external(actor: Dictionary, trait_id: String, enabled: bool) -> bool:
	var trait_data: TraitDefinition = definition(trait_id)
	if trait_data == null or trait_data.kind != "external":
		return false
	var traits: Array = actor["external_traits"]
	if enabled and not traits.has(trait_id):
		traits.append(trait_id)
	elif not enabled:
		traits.erase(trait_id)
	return true
