class_name NeedRules
extends RefCounted

const NEEDS := ["bladder", "hunger", "fatigue", "hygiene_need"]


static func priority(actor: Dictionary, need: String) -> int:
	var score: int = int(actor.get(need, 0))
	if need == "bladder" and score >= 85:
		score += 10
	if need == "hunger" and int(actor.get("energy_reserve", 100)) <= 20:
		score += 15
	if need == "hygiene_need" and score >= 50:
		score += TraitRules.effect(actor, "internal", "hygiene_priority_bonus")
	if score >= 85 and int(actor.get("stress", 0)) >= 40:
		score += 10
	return score


static func change(actor: Dictionary, deltas: Dictionary) -> void:
	for attribute in deltas:
		actor[attribute] = clampi(int(actor.get(attribute, 0)) + int(deltas[attribute]), 0, 100)


static func advance(actor: Dictionary, duration: int, sleeping_minutes: int) -> Dictionary:
	var waking_minutes: int = duration - sleeping_minutes
	var old_unentertained: int = int(actor["unentertained_minutes"])
	var old_unspoken: int = int(actor["unspoken_minutes"])
	var old_stress: int = int(actor["stress"])
	var old_mood: int = int(actor["mood"])
	var hunger_gain: int = _elapsed_units(actor, "hunger", duration, 10)
	var fatigue_gain: int = _elapsed_units(actor, "fatigue", waking_minutes, 10)
	var bladder_gain: int = _elapsed_units(actor, "bladder", duration, 12)
	var hygiene_gain: int = _elapsed_units(actor, "hygiene_need", duration, 20)
	var pressure_total: int = int(actor["bladder"]) + bladder_gain
	change(actor, {
		"hunger": hunger_gain,
		"fatigue": -sleeping_minutes + fatigue_gain,
		"bladder": bladder_gain,
		"hygiene_need": hygiene_gain,
	})
	var spent_minutes: int = int(actor["energy_use_minutes"]) + duration
	actor["energy_use_minutes"] = spent_minutes % 120
	actor["energy_reserve"] = maxi(0, int(actor["energy_reserve"]) - int(spent_minutes / 120))
	actor["unentertained_minutes"] = old_unentertained + waking_minutes
	actor["unspoken_minutes"] = old_unspoken + waking_minutes
	var old_sleep_debt: int = int(actor.get("sleep_debt_minutes", 0))
	var sleep_recovery_rate: int = 1 if bool(actor.get("force_awake", false)) else 2
	actor["sleep_debt_minutes"] = maxi(0, old_sleep_debt + waking_minutes - sleeping_minutes * sleep_recovery_rate)
	var microsleep_minutes: int = int(actor.get("microsleep_awake_minutes", 0))
	if int(actor["sleep_debt_minutes"]) >= 900 and int(actor["fatigue"]) >= 95:
		microsleep_minutes += waking_minutes
	else:
		microsleep_minutes = 0
	var microsleep: bool = microsleep_minutes >= 60
	actor["microsleep_awake_minutes"] = microsleep_minutes - 60 if microsleep else microsleep_minutes
	var critical_needs: int = 0
	for need in ["hunger", "bladder", "fatigue", "hygiene_need"]:
		var threshold: int = 85
		if need == "hygiene_need":
			threshold += TraitRules.effect(actor, "internal", "hygiene_stress_threshold_delta")
		if int(actor[need]) >= threshold:
			critical_needs += 1
	var pain_sources: int = 0
	for need in ["hunger", "bladder", "fatigue"]:
		if int(actor[need]) >= 90:
			pain_sources += 1
	var pain_delta: int = pain_sources * _elapsed_units(actor, "pain_gain", duration, 15) if pain_sources > 0 else -_elapsed_units(actor, "pain_recovery", duration, 20)
	var stress_units: int = _elapsed_units(actor, "stress", duration, 10)
	var sleep_debt_stress: int = _elapsed_units(actor, "sleep_debt_stress", waking_minutes, 60) if int(actor["sleep_debt_minutes"]) >= 720 else 0
	change(actor, {
		"pain": pain_delta,
		"stress": (critical_needs * stress_units if critical_needs > 0 else -stress_units) + sleep_debt_stress,
	})
	var accidents: int = 0
	if pressure_total >= 100:
		accidents = 1 + int((pressure_total - 100) / 75)
		actor["bladder"] = pressure_total - accidents * 75
		change(actor, {"hygiene_need": 35 * accidents, "mood": (-10 + TraitRules.effect(actor, "internal", "incontinence_mood_extra")) * accidents, "stress": 15 * accidents})
	var entertainment_loss: int = _overdue_steps(int(actor["unentertained_minutes"])) - _overdue_steps(old_unentertained)
	var social_loss: int = _overdue_steps(int(actor["unspoken_minutes"])) - _overdue_steps(old_unspoken)
	var discomfort_units: int = _elapsed_units(actor, "mood_discomfort", duration, 20)
	var hygiene_penalty: int = TraitRules.effect(actor, "internal", "hygiene_priority_bonus") / 5 if int(actor["hygiene_need"]) >= 70 else 0
	var social_scale: int = maxi(1, TraitRules.effect(actor, "internal", "social_deprivation_scale"))
	var sleep_debt_mood: int = _elapsed_units(actor, "sleep_debt_mood", waking_minutes, 45) if int(actor["sleep_debt_minutes"]) >= 480 else 0
	var mood_loss: int = critical_needs * discomfort_units + int(actor["pain"] / 25) * discomfort_units + entertainment_loss + social_loss * social_scale + hygiene_penalty * discomfort_units + sleep_debt_mood
	if mood_loss > 0:
		change(actor, {"mood": -mood_loss})
	var hp_damage: int = 0
	if int(actor["energy_reserve"]) == 0:
		hp_damage = _elapsed_units(actor, "starvation_damage", duration, 30) * 5
	return {
		"incontinence_count": accidents,
		"stress_onset": old_stress < 40 and int(actor["stress"]) >= 40,
		"microsleep": microsleep,
		"low_mood_onset": old_mood > 15 and int(actor["mood"]) <= 15,
		"hp_damage": hp_damage,
	}


static func _overdue_steps(minutes: int) -> int:
	return maxi(0, int((minutes - 45) / 20))


static func _elapsed_units(actor: Dictionary, key: String, duration: int, minutes_per_unit: int) -> int:
	var remainders: Dictionary = actor.get("need_time_remainders", {})
	var total: int = int(remainders.get(key, 0)) + duration
	remainders[key] = total % minutes_per_unit
	actor["need_time_remainders"] = remainders
	return int(total / minutes_per_unit)
