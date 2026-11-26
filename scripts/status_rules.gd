class_name StatusRules
extends RefCounted


static func apply(actor: Dictionary, status_id: String, minutes: int, power: int = 1) -> void:
	var statuses: Dictionary = actor["status_effects"]
	var current: Dictionary = statuses.get(status_id, {})
	statuses[status_id] = {
		"remaining": maxi(minutes, int(current.get("remaining", 0))),
		"power": maxi(power, int(current.get("power", 0))),
	}


static func tick(actor: Dictionary, duration: int) -> void:
	var statuses: Dictionary = actor["status_effects"]
	for status_id in statuses.keys():
		var status: Dictionary = statuses[status_id]
		status["remaining"] = int(status["remaining"]) - duration
		if int(status["remaining"]) <= 0:
			statuses.erase(status_id)


static func has(actor: Dictionary, status_id: String) -> bool:
	return (actor.get("status_effects", {}) as Dictionary).has(status_id)


static func power(actor: Dictionary, status_id: String) -> int:
	return int((actor.get("status_effects", {}) as Dictionary).get(status_id, {}).get("power", 0))
