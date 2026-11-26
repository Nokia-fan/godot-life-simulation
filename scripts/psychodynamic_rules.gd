class_name PsychodynamicRules
extends RefCounted


static func default_psychodynamics(actor_id: String) -> Dictionary:
	if actor_id == "an":
		return {
			"wish": "渴望真诚理解与互相陪伴",
			"interpretation_bias": "sensitive", # 敏感，容易关注被拒绝的信号
			"current_interpretation": "对关系抱有期待",
			"expression_style": "frank", # 倾向坦诚
			"defense_level": 1,
			"rejection_sensitivity": true,
		}
	else:
		return {
			"wish": "维护安宁边界与可控秩序",
			"interpretation_bias": "guarded", # 审慎防备
			"current_interpretation": "保持客气与观察",
			"expression_style": "reserved", # 倾向含蓄收敛
			"defense_level": 2,
			"rejection_sensitivity": false,
		}


static func default_relation(actor_id: String, target_id: String) -> Dictionary:
	return {
		"target_id": target_id,
		"affinity": 50,
		"trust": 50,
		"resentment": 0,
		"cycle_pattern": "fear_of_rejection", # 害怕被拒 -> 预先冷淡 -> 对方退开 -> 确信不受欢迎
		"cycle_stage": 0, # 0: 正常, 1: 防备退缩, 2: 固化冷淡
		"positive_evidence": 0, # 正面证据积累（打破恶性循环）
		"negative_evidence": 0, # 负面印证累积
	}


static func default_goals(actor_id: String) -> Array[Dictionary]:
	if actor_id == "an":
		return [
			{
				"id": "improve_relationship",
				"name": "增进与柏的信任",
				"target_actor": "bo",
				"progress": 50,
				"goal_value": 75,
				"completed": false,
			},
			{
				"id": "keep_house_clean",
				"name": "保持居所整洁",
				"target_kind": "clean",
				"progress": 0,
				"goal_value": 2,
				"completed": false,
			}
		]
	else:
		return [
			{
				"id": "stock_food",
				"name": "储备日常食物",
				"target_kind": "food",
				"progress": 1,
				"goal_value": 3,
				"completed": false,
			},
			{
				"id": "maintain_harmony",
				"name": "维持室友平和相处",
				"target_actor": "an",
				"progress": 50,
				"goal_value": 70,
				"completed": false,
			}
		]


static func default_habits(actor_id: String) -> Array[Dictionary]:
	if actor_id == "an":
		return [
			{
				"id": "dining_in_living_room",
				"name": "习惯在客厅用餐",
				"type": "eat",
				"preferred_room": "客厅",
				"mood_bonus": 3,
			},
			{
				"id": "night_reading",
				"name": "睡前阅读故事书",
				"type": "entertainment",
				"preferred_item": "book",
				"mood_bonus": 4,
			}
		]
	else:
		return [
			{
				"id": "bedtime_hygiene",
				"name": "睡前洗漱习惯",
				"type": "wash",
				"preferred_room": "卫生间",
				"mood_bonus": 4,
			},
			{
				"id": "early_radio",
				"name": "定时收听收音机",
				"type": "entertainment",
				"preferred_facility": "radio",
				"mood_bonus": 3,
			}
		]


static func process_social_event(observer: Dictionary, other: Dictionary, event_kind: String, details: Dictionary) -> Dictionary:
	var observer_id: String = str(observer["id"])
	var other_id: String = str(other["id"])
	var psycho: Dictionary = observer.get("psychodynamics", {})
	var relations: Dictionary = observer.get("relations", {})
	if not relations.has(other_id):
		relations[other_id] = default_relation(observer_id, other_id)
	var rel: Dictionary = relations[other_id]

	var result := {
		"event_kind": event_kind,
		"wish": str(psycho.get("wish", "")),
		"interpretation": "",
		"expression": "",
		"affinity_delta": 0,
		"trust_delta": 0,
		"cycle_changed": false,
		"cycle_broken": false,
		"cycle_reinforced": false,
	}

	match event_kind:
		"request_rejected":
			# 请求被拒绝（例如让床或借物）
			if int(rel["trust"]) >= 60:
				result["interpretation"] = "%s理解对方目前也有困难，并非故意拒绝。" % observer["name"]
				result["expression"] = "体谅地退开"
				result["affinity_delta"] = -1
				result["trust_delta"] = 0
			else:
				# 触发被拒恐惧
				rel["negative_evidence"] = int(rel.get("negative_evidence", 0)) + 1
				if int(rel["cycle_stage"]) < 2:
					rel["cycle_stage"] = int(rel["cycle_stage"]) + 1
					result["cycle_changed"] = true
					result["cycle_reinforced"] = true
				result["interpretation"] = "%s感到被冷落，内心暗想：果然对方并不在意自己。" % observer["name"]
				result["expression"] = "沉默而戒备地退开"
				result["affinity_delta"] = -3
				result["trust_delta"] = -4

		"appointment_kept":
			# 真实履约（共同活动）
			rel["positive_evidence"] = int(rel.get("positive_evidence", 0)) + 1
			if int(rel["cycle_stage"]) > 0 and int(rel["positive_evidence"]) >= 2:
				rel["cycle_stage"] = 0
				result["cycle_broken"] = true
				result["cycle_changed"] = true
			result["interpretation"] = "%s切实感受到对方的可靠与守信，心防有所松动。" % observer["name"]
			result["expression"] = "真诚微笑与回应"
			result["affinity_delta"] = 4
			result["trust_delta"] = 5

		"appointment_broken_emergency":
			# 因突发紧急身体状况失约
			result["interpretation"] = "%s得知对方是因为紧急身体状况才未能赴约，表示理解与关心。" % observer["name"]
			result["expression"] = "询问对方身体安否"
			result["affinity_delta"] = 0
			result["trust_delta"] = -1

		"appointment_broken_unexcused":
			# 无故爽约
			rel["negative_evidence"] = int(rel.get("negative_evidence", 0)) + 1
			if int(rel["cycle_stage"]) < 2:
				rel["cycle_stage"] = int(rel["cycle_stage"]) + 1
				result["cycle_changed"] = true
				result["cycle_reinforced"] = true
			result["interpretation"] = "%s在约好的地点空等，感到承诺被轻慢对待。" % observer["name"]
			result["expression"] = "冷淡疏离"
			result["affinity_delta"] = -5
			result["trust_delta"] = -8

		"comfort_received":
			# 得到安慰
			rel["positive_evidence"] = int(rel.get("positive_evidence", 0)) + 1
			if int(rel["cycle_stage"]) > 0:
				rel["cycle_stage"] = int(rel["cycle_stage"]) - 1
				result["cycle_changed"] = true
				if int(rel["cycle_stage"]) == 0:
					result["cycle_broken"] = true
			result["interpretation"] = "%s感到对方在关照自己的感受，体会到了支持与被接纳。" % observer["name"]
			result["expression"] = "放松并流露感激"
			result["affinity_delta"] = 5
			result["trust_delta"] = 4

		"chat_warm":
			# 良好交流
			rel["positive_evidence"] = int(rel.get("positive_evidence", 0)) + 1
			result["interpretation"] = "%s觉得与对方相处舒适愉快。" % observer["name"]
			result["expression"] = "神情自然坦率"
			result["affinity_delta"] = 3
			result["trust_delta"] = 2

	# 更新亲近度与信任度
	rel["affinity"] = clampi(int(rel["affinity"]) + int(result["affinity_delta"]), -100, 100)
	rel["trust"] = clampi(int(rel["trust"]) + int(result["trust_delta"]), 0, 100)
	psycho["current_interpretation"] = result["interpretation"]
	return result


static func evaluate_habit(actor: Dictionary, action_type: String, context: Dictionary) -> int:
	var habits: Array = actor.get("habits", [])
	var bonus: int = 0
	for habit in habits:
		if str(habit.get("type", "")) != action_type:
			continue
		var room_match: bool = true
		if habit.has("preferred_room"):
			room_match = (str(actor.get("location", "")) == str(habit["preferred_room"]))
		if room_match:
			bonus += int(habit.get("mood_bonus", 0))
	return bonus


static func update_goals_on_event(actor: Dictionary, event_type: String, details: Dictionary = {}) -> void:
	if not bool(actor.get("goals_enabled", true)):
		return
	var goals: Array = actor.get("personal_goals", [])
	for goal in goals:
		if not goal is Dictionary or bool(goal.get("completed", false)):
			continue
		var goal_id: String = str(goal.get("id", ""))
		match event_type:
			"social_success":
				var target_actor: String = str(details.get("target_actor", ""))
				if goal_id in ["improve_relationship", "maintain_harmony"]:
					if target_actor.is_empty() or str(goal.get("target_actor", "")) == target_actor:
						var delta: int = int(details.get("progress_delta", 2))
						goal["progress"] = mini(int(goal.get("goal_value", 100)), int(goal.get("progress", 0)) + delta)
						if int(goal["progress"]) >= int(goal.get("goal_value", 100)):
							goal["completed"] = true
			"food_stocked":
				if goal_id == "stock_food":
					var current_count: int = int(details.get("count", int(goal.get("progress", 0)) + 1))
					goal["progress"] = current_count
					if int(goal["progress"]) >= int(goal.get("goal_value", 3)):
						goal["completed"] = true
			"clean_environment":
				if goal_id == "keep_house_clean":
					goal["progress"] = mini(int(goal.get("goal_value", 2)), int(goal.get("progress", 0)) + 1)
					if int(goal["progress"]) >= int(goal.get("goal_value", 2)):
						goal["completed"] = true
