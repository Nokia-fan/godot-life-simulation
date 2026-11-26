class_name LifeSimulation
extends RefCounted

const SAVE_PATH: String = "res://saves/prototype.save"

var minute: int = 8 * 60
var scenario: String = "日常场景"
var actors: Dictionary = {}
var item_world: ItemWorld = ItemWorld.new()
var map_world: MapWorld = MapWorld.new()
var spatial_events: Array[Dictionary] = []
var bed_occupant: String = "bo"
var facilities_occupancy: Dictionary = {"bed": "bo", "toilet": "", "wash": "", "sofa": ""}
var player_actor_id: String = ""
var player_autonomy: bool = false
var appointments: Array[Dictionary] = []
var next_appointment_id: int = 1
var events: Array[String] = []
var combat_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	reset()


func reset() -> void:
	minute = 8 * 60
	scenario = "日常场景"
	item_world.reset()
	map_world.reset()
	spatial_events.clear()
	item_world.spawn("bread", 1, "room", "厨房")
	item_world.spawn("book", 1, "room", "客厅")
	bed_occupant = "bo"
	facilities_occupancy = {"bed": "bo", "toilet": "", "wash": "", "sofa": ""}
	player_actor_id = ""
	player_autonomy = false
	appointments.clear()
	next_appointment_id = 1
	actors = {
		"an": {
			"id": "an", "name": "阿禾", "location": "客厅",
			"life_state": "alive", "body_condition": "intact", "species": "人类",
			"gender": "女", "attracted_to": ["男"], "adult": true,
			"beauty": 64, "aesthetic_tags": ["可爱", "清爽"],
			"aesthetic_likes": {"冷艳": 6, "高冷": 3}, "aesthetic_dislikes": {"邋遢": -8},
			"personality_likes": {"可靠": 3, "热心": 2}, "personality_dislikes": {"粗鲁": -5},
			"mbti": "INFP", "personality_keywords": ["善良", "好奇"], "social_preference": 2,
			"first_impressions": {},
			"external_traits": ["双手", "双足", "口部可用", "自然嗓音"],
			"internal_traits": ["灵巧", "喜甜"], "death_minute": -1, "cause_of_death": "",
			"remaining_parts": CorpseRules.PARTS.duplicate(), "seen_corpse_damage": {},
			"hunger": 80, "fatigue": 72, "mood": 50,
			"hp": 100, "max_hp": 100, "status_effects": {}, "sleep_debt_minutes": 0, "force_awake": false, "microsleep_awake_minutes": 0,
			"attack_bonus": 2, "defense": 12, "damage_dice": "1d6",
			"environment_minutes": 0,
			"energy_reserve": 65, "energy_use_minutes": 0, "pain": 0, "stress": 0,
			"bladder": 50, "hygiene_need": 47,
			"unentertained_minutes": 30, "unspoken_minutes": 30,
			"affinity": 50,
			"food_preferences": {"乳制品": -3},
			"known_food_rooms": ["厨房"], "memory_bed_occupied": false,
			"bed_request_made": false, "asked_for_food": false, "next_food_search_minute": 0,
			"next_toilet_attempt_minute": 0, "next_wash_attempt_minute": 0,
			"sleeping": false, "sleep_until": 0,
			"harm_thought_recorded": false,
			"current_action": {"type": "idle", "duration": 0, "remaining_minutes": 0, "facility": "", "target": "", "data": {}},
			"psychodynamics": PsychodynamicRules.default_psychodynamics("an"),
			"relations": {"bo": PsychodynamicRules.default_relation("an", "bo")},
			"personal_goals": PsychodynamicRules.default_goals("an"),
			"goals_enabled": true,
			"habits": PsychodynamicRules.default_habits("an"),
			"memories": [],
		},
		"bo": {
			"id": "bo", "name": "柏", "location": "卧室",
			"life_state": "alive", "body_condition": "intact", "species": "人类",
			"gender": "男", "attracted_to": ["女"], "adult": true,
			"beauty": 70, "aesthetic_tags": ["冷艳", "高冷"],
			"aesthetic_likes": {"可爱": 5, "清爽": 4}, "aesthetic_dislikes": {"邋遢": -10},
			"personality_likes": {"善良": 3}, "personality_dislikes": {"傲慢": -5},
			"mbti": "ISTJ", "personality_keywords": ["谨慎", "可靠"], "social_preference": 0,
			"first_impressions": {},
			"external_traits": ["双手", "双足", "口部可用", "自然嗓音", "健壮体格"],
			"internal_traits": ["洁癖", "安抚气质"], "death_minute": -1, "cause_of_death": "",
			"remaining_parts": CorpseRules.PARTS.duplicate(), "seen_corpse_damage": {},
			"hunger": 65, "fatigue": 38, "mood": 45,
			"hp": 100, "max_hp": 100, "status_effects": {}, "sleep_debt_minutes": 0, "force_awake": false, "microsleep_awake_minutes": 0,
			"attack_bonus": 2, "defense": 12, "damage_dice": "1d6",
			"environment_minutes": 0,
			"energy_reserve": 65, "energy_use_minutes": 0, "pain": 0, "stress": 0,
			"bladder": 55, "hygiene_need": 45,
			"unentertained_minutes": 30, "unspoken_minutes": 40,
			"affinity": 50,
			"food_preferences": {"甜": -3, "乳制品": 5},
			"known_food_rooms": ["厨房"], "memory_bed_occupied": false,
			"bed_request_made": false, "asked_for_food": false, "next_food_search_minute": 0,
			"next_toilet_attempt_minute": 0, "next_wash_attempt_minute": 0,
			"sleeping": true, "sleep_until": 9 * 60,
			"harm_thought_recorded": false,
			"current_action": {"type": "sleep", "duration": 60, "remaining_minutes": 60, "facility": "bed", "target": "", "data": {}},
			"psychodynamics": PsychodynamicRules.default_psychodynamics("bo"),
			"relations": {"an": PsychodynamicRules.default_relation("bo", "an")},
			"personal_goals": PsychodynamicRules.default_goals("bo"),
			"goals_enabled": true,
			"habits": PsychodynamicRules.default_habits("bo"),
			"memories": [],
		},
	}
	events.clear()
	_record("场景开始：厨房剩一份甜奶面包；柏正在卧室的床上睡觉。")
	_record("阿禾和柏都记得厨房有食物，但不知道它何时会吃完。")


func reset_sealed_room() -> void:
	reset()
	scenario = "封闭房间试验"
	item_world.reset()
	bed_occupant = ""
	facilities_occupancy = {"bed": "", "toilet": "", "wash": "", "sofa": ""}
	for actor_id in actors:
		var actor: Dictionary = actors[actor_id]
		actor["location"] = "密室"
		actor["known_food_rooms"] = []
		actor["sleeping"] = false
		actor["sleep_until"] = 0
		actor["hunger"] = 70
		actor["fatigue"] = 65
		actor["bladder"] = 35
		actor["hygiene_need"] = 30
		actor["mood"] = 60
		actor["energy_reserve"] = 65 if str(actor_id) == "an" else 45
		actor["current_action"] = {"type": "idle", "duration": 0, "remaining_minutes": 0, "facility": "", "target": "", "data": {}}
	events.clear()
	_record("封闭房间试验：阿禾与柏在没有出口、设施和食物的密室中。")
	_record("两人可以尝试交流和休息，但当前没有通向外界的路。")


func set_player_control(actor_id: String, autonomy: bool) -> void:
	if not actors.has(actor_id):
		return
	player_actor_id = actor_id
	player_autonomy = autonomy
	_record("控制层设置：%s为当前操控角色；主动托管状态：%s。" % [
		actors[actor_id]["name"] if actors.has(actor_id) else actor_id,
		"开启（自主生活）" if autonomy else "关闭（完全手动）"
	])


func set_goals_enabled(actor_id: String, enabled: bool) -> void:
	if actors.has(actor_id):
		actors[actor_id]["goals_enabled"] = enabled
		_record("%s的个人目标已%s。" % [actors[actor_id]["name"], "开启" if enabled else "关闭"])


func snapshot() -> Dictionary:
	return {
		"version": 2,
		"minute": minute,
		"scenario": scenario,
		"actors": actors.duplicate(true),
		"items": item_world.snapshot(),
		"food_portions_by_room": _food_counts(),
		"bed_occupant": bed_occupant,
		"facilities_occupancy": facilities_occupancy.duplicate(true),
		"player_actor_id": player_actor_id,
		"player_autonomy": player_autonomy,
		"appointments": appointments.duplicate(true),
		"next_appointment_id": next_appointment_id,
		"events": events.duplicate(),
		"map": map_world.snapshot(),
		"spatial_events": spatial_events.duplicate(true),
		"combat_seed": combat_rng.seed,
		"combat_state": combat_rng.state,
	}


func time_text() -> String:
	return "%02d:%02d" % [int((minute % 1440) / 60), minute % 60]


func reset_building_demo() -> void:
	reset()
	scenario = "建筑空间试验"
	_place_actor(actors["an"], "街道")
	events.clear()
	_record("建筑试验：阿禾在住宅外的街道，前门关闭；厨房玻璃窗完好。观察外景不会进入住宅。")


func travel_to(actor_id: String, destination: String) -> bool:
	if not _can_act(actor_id) or map_world.get_space(destination).is_empty():
		return false
	if str(actors[actor_id]["location"]) == destination:
		return false
	return _move(actors[actor_id], destination)


func _can_act(actor_id: String) -> bool:
	return actors.has(actor_id) and str(actors[actor_id]["life_state"]) == "alive" and not bool(actors[actor_id]["sleeping"])


func operate_boundary(actor_id: String, boundary_id: String, action: String) -> bool:
	if not _can_act(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	var boundary: Dictionary = map_world.get_boundary(boundary_id)
	if boundary.is_empty() or str(actor["location"]) not in [str(boundary["from_space"]), str(boundary["to_space"])]:
		_record("%s无法操作远处的边界。" % actor["name"])
		return false
	var reason: String = BodyRules.check(actor, "grasp")
	if not reason.is_empty():
		_record("%s无法操作%s：%s。" % [actor["name"], boundary["name"], reason])
		return false
	if not map_world.change_boundary(boundary_id, action):
		_record("%s的状态不允许这次操作。" % boundary["name"])
		return false
	_advance_time(30 if action == "break" else 2)
	_record("%s%s了%s；当前状态：%s。" % [actor["name"], {"open": "打开", "close": "关闭", "break": "破坏"}.get(action, action), boundary["name"], _boundary_state_text(boundary_id)])
	return true


func observe_place(actor_id: String) -> bool:
	if not _can_act(actor_id):
		return false
	map_world.discover_views(actor_id, str(actors[actor_id]["location"]))
	_advance_time(1)
	_record("%s观察周围：\n%s" % [actors[actor_id]["name"], scene_text(actor_id)])
	return true


func scene_text(actor_id: String) -> String:
	if not actors.has(actor_id):
		return ""
	var room: String = str(actors[actor_id]["location"])
	var space: Dictionary = map_world.get_space(room)
	var lines: Array[String] = [str(space.get("description", "")), map_world.render_environment(space.get("tags", []))]
	for view in map_world.observable_views(room):
		lines.append("外景：%s" % view["description"])
	lines.append("当前可见：%s" % _visible_contents(room, actor_id))
	for boundary_id in map_world.boundary_ids():
		var boundary: Dictionary = map_world.get_boundary(boundary_id)
		if room not in [str(boundary["from_space"]), str(boundary["to_space"])]:
			continue
		lines.append("%s：%s" % [boundary["name"], _boundary_state_text(boundary_id)])
		if bool(map_world.channels(boundary_id).get("visual", false)):
			var other_room: String = str(boundary["to_space"] if str(boundary["from_space"]) == room else boundary["from_space"])
			lines.append("透过%s看到%s：%s" % [boundary["name"], other_room, _visible_contents(other_room, actor_id)])
	var exits: Dictionary = map_world.exits(room)
	var exit_text: String = "、".join(exits.keys()) if not exits.is_empty() else "暂无"
	if exits.is_empty() and not map_world.exits(room, true).is_empty():
		exit_text += "；关闭的门可先打开"
	lines.append("可直接通过：%s" % exit_text)
	return "\n".join(lines)


func _boundary_state_text(boundary_id: String) -> String:
	var phase: String = map_world.boundary_phase(boundary_id)
	return str({"open": "打开", "closed": "关闭", "intact": "完好", "broken": "破损"}.get(phase, phase))


func _visible_contents(room: String, viewer_id: String) -> String:
	var labels: Array[String] = []
	for actor_id in actors:
		var actor: Dictionary = actors[actor_id]
		if actor_id != viewer_id and str(actor["location"]) == room:
			labels.append("%s（%s）" % [actor["name"], "遗体" if str(actor["life_state"]) == "dead" else ("休息中" if bool(actor["sleeping"]) else "清醒")])
	for item in item_world.snapshot():
		if str(item["holder_kind"]) == "room" and str(item["holder_id"]) == room:
			labels.append("%s ×%d" % [item["display_name"], int(item["quantity"])])
	for facility in map_world.facilities_in(room):
		labels.append(str(facility["name"]))
	return "、".join(labels) if not labels.is_empty() else "无人、无物品或设施"


func save_game(path: String = SAVE_PATH) -> bool:
	if not path.begins_with("res://saves/") or path.contains(".."):
		return false
	var absolute_path: String = ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute_path.get_base_dir()) != OK:
		return false
	var file: FileAccess = FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_var({"version": 2, "simulation": snapshot()}, false)
	file.flush()
	var error: Error = file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(absolute_path + ".tmp", absolute_path) != OK:
		return false
	_record("已保存共享盘上的本地存档。")
	return true


func load_game(path: String = SAVE_PATH) -> bool:
	if not path.begins_with("res://saves/") or path.contains("..") or not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data: Variant = file.get_var(false)
	file.close()
	var version: int = int(data.get("version", 0)) if data is Dictionary else 0
	if not data is Dictionary or version not in [1, 2] or not data.get("simulation") is Dictionary:
		return false
	var saved: Dictionary = data["simulation"]
	if not saved.get("actors") is Dictionary or not saved.get("items") is Array or not saved.get("map") is Dictionary:
		return false
	if not saved.get("minute") is int or int(saved["minute"]) < 0 or not saved.get("scenario") is String or not saved.get("events") is Array or not saved.get("spatial_events") is Array:
		return false
	if not saved.get("combat_seed") is int or not saved.get("combat_state") is int:
		return false
	var candidate_map: MapWorld = MapWorld.new()
	var candidate_items: ItemWorld = ItemWorld.new()
	if not candidate_map.restore_state(saved["map"]) or not candidate_items.restore_state(saved["items"]):
		return false
	var saved_actors: Dictionary = saved["actors"]
	var template: LifeSimulation = LifeSimulation.new()
	if saved_actors.size() != template.actors.size():
		return false
	for actor_id in template.actors:
		if not saved_actors.get(actor_id) is Dictionary:
			return false
		var actor: Dictionary = saved_actors[actor_id]
		var expansion_fields: Array[String] = ["psychodynamics", "relations", "personal_goals", "goals_enabled", "habits", "memories", "current_action"]
		for field in template.actors[actor_id]:
			if not actor.has(field):
				if field in expansion_fields:
					actor[field] = template.actors[actor_id][field]
				else:
					return false
			elif typeof(actor[field]) != typeof(template.actors[actor_id][field]):
				return false
		if str(actor["id"]) != actor_id or candidate_map.get_space(str(actor["location"])).is_empty() or str(actor["life_state"]) not in ["alive", "dead"]:
			return false
		for status in (actor["status_effects"] as Dictionary).values():
			if not status is Dictionary or not status.get("remaining") is int or not status.get("power") is int:
				return false
		for field in ["external_traits", "internal_traits", "aesthetic_tags", "attracted_to", "personality_keywords", "remaining_parts"]:
			for value in actor[field]:
				if not value is String:
					return false
		for food_room in actor["known_food_rooms"]:
			if candidate_map.get_space(str(food_room)).is_empty():
				return false
	for viewer_id in candidate_map.snapshot()["known_views"]:
		if not saved_actors.has(viewer_id):
			return false
	for item in candidate_items.snapshot():
		if str(item["holder_kind"]) == "actor" and not saved_actors.has(str(item["holder_id"])):
			return false
		if str(item["holder_kind"]) == "room" and candidate_map.get_space(str(item["holder_id"])).is_empty():
			return false
	for event in saved["events"]:
		if not event is String:
			return false
	for event in saved["spatial_events"]:
		if not event is Dictionary:
			return false
	var saved_bed: String = str(saved.get("bed_occupant", ""))
	if not saved_bed.is_empty() and (not saved_actors.has(saved_bed) or not candidate_map.has_facility(str(saved_actors[saved_bed]["location"]), "bed")):
		return false
	if not _valid_expansion_state(saved, saved_actors, candidate_map):
		return false
	var candidate_next_id: int = int(saved.get("next_appointment_id", 1))
	for appt in saved.get("appointments", []):
		candidate_next_id = maxi(candidate_next_id, int(appt["id"]) + 1)
	map_world = candidate_map
	item_world = candidate_items
	actors = saved_actors.duplicate(true)
	minute = int(saved["minute"])
	scenario = str(saved["scenario"])
	bed_occupant = saved_bed
	facilities_occupancy = saved.get("facilities_occupancy", {"bed": saved_bed, "toilet": "", "wash": "", "sofa": ""})
	player_actor_id = str(saved.get("player_actor_id", "an"))
	player_autonomy = bool(saved.get("player_autonomy", false))
	appointments.assign(saved.get("appointments", []))
	next_appointment_id = candidate_next_id
	events.assign(saved["events"])
	spatial_events.assign(saved["spatial_events"])
	combat_rng.seed = int(saved["combat_seed"])
	combat_rng.state = int(saved["combat_state"])
	_record("已恢复存档：角色、物品、建筑边界与知识均已还原。")
	return true


func _valid_expansion_state(saved: Dictionary, people: Dictionary, world: MapWorld) -> bool:
	var controlled: Variant = saved.get("player_actor_id", "an")
	if not controlled is String or (not str(controlled).is_empty() and not people.has(controlled)) or not saved.get("player_autonomy", false) is bool:
		return false
	var occupancy: Variant = saved.get("facilities_occupancy", {"bed": saved.get("bed_occupant", ""), "toilet": "", "wash": "", "sofa": ""})
	if not occupancy is Dictionary or not _matches_fields(occupancy, {"bed": "", "toilet": "", "wash": "", "sofa": ""}):
		return false
	for kind in occupancy:
		if kind not in ["bed", "toilet", "wash", "sofa"] or not occupancy[kind] is String:
			return false
		var owner: String = occupancy[kind]
		if not owner.is_empty() and (not people.has(owner) or not world.has_facility(str(people[owner]["location"]), kind)):
			return false
	if str(occupancy.get("bed", "")) != str(saved.get("bed_occupant", "")):
		return false
	if not saved.get("appointments", []) is Array or not saved.get("next_appointment_id", 1) is int or int(saved.get("next_appointment_id", 1)) < 1:
		return false
	var ids: Dictionary = {}
	for appt in saved.get("appointments", []):
		if not appt is Dictionary or not _matches_fields(appt, {"id": 1, "inviter": "", "invitee": "", "activity": "", "location": "", "time": 0, "status": "", "reason": ""}):
			return false
		if int(appt["id"]) < 1 or ids.has(appt["id"]) or int(appt["time"]) < 0:
			return false
		ids[appt["id"]] = true
		if not people.has(appt["inviter"]) or not people.has(appt["invitee"]) or appt["inviter"] == appt["invitee"] or world.get_space(appt["location"]).is_empty():
			return false
		if appt["status"] not in ["pending", "accepted", "rejected", "completed", "broken"] or appt["activity"] not in ["dine", "chat"]:
			return false
	for actor_id in people:
		var actor: Dictionary = people[actor_id]
		if not _matches_fields(actor["psychodynamics"], PsychodynamicRules.default_psychodynamics(actor_id)):
			return false
		if not _matches_fields(actor["current_action"], {"type": "idle", "duration": 0, "remaining_minutes": 0, "facility": "", "target": "", "data": {}}):
			return false
		for other_id in actor["relations"]:
			if not people.has(other_id) or not actor["relations"][other_id] is Dictionary:
				return false
			var rel: Dictionary = actor["relations"][other_id]
			if not _matches_fields(rel, PsychodynamicRules.default_relation(actor_id, other_id)):
				return false
			if rel["target_id"] != other_id or int(rel["cycle_stage"]) < 0 or int(rel["cycle_stage"]) > 2:
				return false
		for goal in actor["personal_goals"]:
			if not goal is Dictionary or not _matches_fields(goal, {"id": "", "name": "", "progress": 0, "goal_value": 0, "completed": false}):
				return false
		for habit in actor["habits"]:
			if not habit is Dictionary or not _matches_fields(habit, {"id": "", "name": "", "type": "", "mood_bonus": 0}):
				return false
	return true


func _matches_fields(value: Dictionary, sample: Dictionary) -> bool:
	for field in sample:
		if not value.has(field) or typeof(value[field]) != typeof(sample[field]):
			return false
	return true


func pass_time(duration: int) -> bool:
	if duration < 1 or duration > 1440:
		return false
	var remaining: int = duration
	while remaining > 0:
		var interval: int = mini(60, remaining)
		_advance_time(interval)
		remaining -= interval
	_record("场景操作：%d分钟没有主动行动。" % duration)
	return true


func step() -> void:
	_check_appointments()

	# 当配置了主角且主角处于手动状态（非托管）时
	if not player_actor_id.is_empty() and not player_autonomy:
		var player_actor: Dictionary = actors.get(player_actor_id, {})
		var other_id: String = _other_actor_id(player_actor_id)
		var other_actor: Dictionary = actors.get(other_id, {})
		
		# NPC 独立生活自主行动
		if str(other_actor.get("life_state", "")) == "alive" and not bool(other_actor.get("sleeping", false)):
			_perform_autonomous_turn(other_actor)
		elif str(other_actor.get("life_state", "")) == "alive" and bool(other_actor.get("sleeping", false)):
			_advance_time(15)
		else:
			_advance_time(15)
			_record("%s处于手动模式，正在等待玩家指令。" % player_actor["name"])
		return

	# 全局自主模式（旧测试环境或玩家开启了托管）
	var actor_id: String = _choose_actor()
	if actor_id.is_empty():
		_advance_time(10)
		_record("没有清醒且在世的角色可行动。")
		return
	var actor: Dictionary = actors[actor_id]
	_perform_autonomous_turn(actor)


func _perform_autonomous_turn(actor: Dictionary) -> void:
	var actor_id: String = str(actor["id"])
	if StatusRules.power(actor, "恐惧") >= 3:
		for other_id in actors:
			if other_id == actor_id:
				continue
			var seen: Dictionary = actors[other_id]
			if str(seen["life_state"]) == "dead" and str(seen["location"]) == str(actor["location"]):
				var exits: Dictionary = map_world.exits(str(actor["location"]))
				if not exits.is_empty():
					_move(actor, str(exits.keys()[0]))
					_record("%s被残缺遗体吓退，暂时离开现场。" % actor["name"])
					return

	# 检查是否有临近的赴约需要前往
	for appt in appointments:
		if str(appt["status"]) == "accepted" and (str(appt["inviter"]) == actor_id or str(appt["invitee"]) == actor_id):
			if minute >= int(appt["time"]) - 20 and minute <= int(appt["time"]) + 15:
				if str(actor["location"]) != str(appt["location"]):
					_record("%s正在动身前往%s以赴约。" % [actor["name"], appt["location"]])
					_move(actor, str(appt["location"]))
					return

	match _choose_need(actor):
		"hunger":
			if _try_crisis_food(actor):
				return
			if item_world.first("bread", "actor", actor_id) != -1 or not (actor["known_food_rooms"] as Array).is_empty():
				_seek_food(actor)
			else:
				_search_for_food(actor)
		"fatigue":
			_seek_rest(actor)
		"bladder":
			_seek_toilet(actor)
		"hygiene_need":
			_seek_wash(actor)
		"mood":
			if _should_seek_company(actor):
				_seek_company(actor)
			else:
				_seek_entertainment(actor)
		_:
			_advance_time(30 if scenario == "封闭房间试验" else 15)
			_record("%s在%s整理思绪，暂时没有迫切需求。" % [actor["name"], actor["location"]])


func set_body_feature(actor_id: String, feature: String, enabled: bool) -> void:
	if not actors.has(actor_id):
		return
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive":
		return
	var trait_id: String = {"hands": "双手", "feet": "双足", "mouth": "口部可用", "voice": "自然嗓音"}.get(feature, "")
	if trait_id.is_empty() or not TraitRules.set_external(actor, trait_id, enabled):
		return
	_record("演示设置：%s的%s现在%s。" % [actor["name"], feature, "可用" if enabled else "不可用"])


func set_force_awake(actor_id: String, enabled: bool) -> bool:
	if not actors.has(actor_id) or str(actors[actor_id]["life_state"]) != "alive":
		return false
	actors[actor_id]["force_awake"] = enabled
	_record("%s%s强撑不睡。" % [actors[actor_id]["name"], "决定" if enabled else "不再"])
	return true


func add_food(room: String) -> bool:
	if map_world.get_space(room).is_empty():
		return false
	item_world.spawn("bread", 1, "room", room)
	for actor_id in actors:
		if str(actors[actor_id]["life_state"]) != "alive":
			continue
		var known_rooms: Array = actors[actor_id]["known_food_rooms"]
		known_rooms.erase(room)
		known_rooms.push_front(room)
		actors[actor_id]["next_food_search_minute"] = 0
		PsychodynamicRules.update_goals_on_event(actors[actor_id], "food_stocked", {"count": item_world.count("bread", "room", "厨房")})
	_record("场景操作：在%s放了一份甜奶面包；在世角色得知了位置。" % room)
	return true


func pick_up_item(actor_id: String, instance_id: int) -> bool:
	if not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	var instance: Dictionary = item_world.get_instance(instance_id)
	if instance.is_empty():
		return false
	if str(instance["holder_kind"]) != "room" or str(instance["holder_id"]) != str(actor["location"]):
		return false
	var reason: String = BodyRules.check(actor, "grasp")
	_advance_time(maxi(1, 5 + TraitRules.effect(actor, "internal", "pickup_time_delta") + (5 if StatusRules.has(actor, "恍惚") else 0) + (10 if StatusRules.has(actor, "感知失真") else 0)))
	if not reason.is_empty():
		_record("%s想拿起%s，但%s。" % [actor["name"], item_world.definition(str(instance["item_id"])).display_name, reason])
		return false
	var room: String = str(instance["holder_id"])
	var item_name: String = item_world.definition(str(instance["item_id"])).display_name
	item_world.transfer_one(instance_id, "actor", actor_id)
	if str(instance["item_id"]) == "bread" and item_world.count("bread", "room", room) == 0:
		(actor["known_food_rooms"] as Array).erase(room)
	_record("%s在%s拾起了%s。" % [actor["name"], room, item_name])
	return true


func drop_item(actor_id: String, instance_id: int) -> bool:
	if not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	var instance: Dictionary = item_world.get_instance(instance_id)
	if instance.is_empty():
		return false
	if str(instance["holder_kind"]) != "actor" or str(instance["holder_id"]) != actor_id:
		return false
	var item_name: String = item_world.definition(str(instance["item_id"])).display_name
	item_world.transfer_one(instance_id, "room", str(actor["location"]))
	if str(instance["item_id"]) == "bread":
		var known_rooms: Array = actor["known_food_rooms"]
		known_rooms.erase(str(actor["location"]))
		known_rooms.push_front(str(actor["location"]))
	_advance_time(2)
	_record("%s把%s放在%s。" % [actor["name"], item_name, actor["location"]])
	return true


func take_item_from_corpse(actor_id: String, corpse_id: String, instance_id: int) -> bool:
	if not actors.has(actor_id) or not actors.has(corpse_id):
		return false
	var actor: Dictionary = actors[actor_id]
	var corpse: Dictionary = actors[corpse_id]
	var instance: Dictionary = item_world.get_instance(instance_id)
	if str(actor["life_state"]) != "alive" or str(corpse["life_state"]) != "dead":
		return false
	if str(actor["location"]) != str(corpse["location"]) or instance.is_empty():
		return false
	if str(instance["holder_kind"]) != "actor" or str(instance["holder_id"]) != corpse_id:
		return false
	if not BodyRules.check(actor, "grasp").is_empty():
		return false
	item_world.transfer_one(instance_id, "actor", actor_id)
	_advance_time(5)
	_record("%s从%s的遗体上取走了%s。" % [actor["name"], corpse["name"], item_world.definition(str(instance["item_id"])).display_name])
	return true


func mark_dead(actor_id: String, cause: String = "未记录") -> bool:
	if not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	actor["life_state"] = "dead"
	actor["sleeping"] = false
	actor["death_minute"] = minute
	actor["cause_of_death"] = cause
	_record("%s死亡，遗体留在%s；身份、特质和随身物品仍在。" % [actor["name"], actor["location"]])
	_observe_corpses()
	return true


func damage_actor(actor_id: String, amount: int, cause: String) -> bool:
	if amount <= 0 or not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	actor["hp"] = maxi(0, int(actor["hp"]) - amount)
	if int(actor["hp"]) > 0 and bool(actor["sleeping"]):
		wake_up(actor_id, "受到伤害：%s" % cause)
	if int(actor["hp"]) == 0:
		mark_dead(actor_id, cause)
	return true


func attack_character(actor_id: String, target_id: String) -> bool:
	if actor_id == target_id or not actors.has(actor_id) or not actors.has(target_id):
		return false
	var actor: Dictionary = actors[actor_id]
	var target: Dictionary = actors[target_id]
	if str(actor["life_state"]) != "alive" or str(target["life_state"]) != "alive" or str(actor["location"]) != str(target["location"]):
		return false
	if StatusRules.has(actor, "恐惧") or not BodyRules.check(actor, "grasp").is_empty():
		return false
	var result: Dictionary = CombatRules.resolve(actor, target, combat_rng)
	_advance_time(5)
	if str(target["life_state"]) != "alive":
		return true
	NeedRules.change(actor, {"affinity": -10})
	NeedRules.change(target, {"affinity": -20, "stress": 10})
	StatusRules.apply(target, "恐惧", 60)
	if bool(result["hit"]):
		damage_actor(target_id, int(result["damage"]), "遭到攻击")
	_record("%s攻击%s：掷出 d20=%d，%s，造成 %d 点伤害（%s）；%s当前 HP %d。" % [
		actor["name"], target["name"], int(result["roll"]), "命中" if bool(result["hit"]) else "未命中",
		int(result["damage"]), actor["damage_dice"], target["name"], int(target["hp"]),
	])
	return true


func interact_with_character(actor_id: String, target_id: String, action_id: String) -> bool:
	if actor_id == target_id or not actors.has(actor_id) or not actors.has(target_id):
		return false
	var verbal_actions: Array[String] = ["speak", "greet", "chat", "confide", "comfort", "argue", "bully"]
	if action_id not in verbal_actions + ["embrace", "kiss"]:
		return false
	var actor: Dictionary = actors[actor_id]
	var target: Dictionary = actors[target_id]
	if str(actor["life_state"]) != "alive" or str(actor["location"]) != str(target["location"]):
		return false
	var reason: String = BodyRules.check(actor, "speak" if action_id in verbal_actions else action_id)
	if not reason.is_empty():
		_advance_time(1)
		_record("%s尝试%s%s失败：%s。" % [actor["name"], _interaction_name(action_id), target["name"], reason])
		return false
	if str(target["life_state"]) == "dead":
		if action_id not in ["speak", "embrace", "kiss"]:
			return false
		_advance_time(20 if action_id == "speak" else 10)
		NeedRules.change(actor, {"mood": CorpseRules.interaction_mood(actor, target, action_id)})
		if action_id == "speak":
			actor["unspoken_minutes"] = maxi(0, int(actor["unspoken_minutes"]) - 60)
		_record("%s%s%s的遗体；遗体没有回应，%s的特质仍可感知。" % [
			actor["name"], _interaction_name(action_id), target["name"], target["name"],
		])
		return true
	if bool(target["sleeping"]):
		return false
	if action_id in verbal_actions:
		if action_id == "greet":
			assess_first_impression(actor_id, target_id)
			assess_first_impression(target_id, actor_id)
		var comfortable: bool = (
			int(actor["hygiene_need"]) < 70 and int(target["hygiene_need"]) < 70
			and int(actor["affinity"]) >= 40 and int(target["affinity"]) >= 40
		)
		if action_id == "confide" and not comfortable:
			_advance_time(5)
			_record("%s想向%s倾诉，但当前关系或环境让对方没有接受。" % [actor["name"], target["name"]])
			PsychodynamicRules.process_social_event(actor, target, "request_rejected", {})
			return false
		var friendly: bool = action_id in ["speak", "greet", "chat", "confide", "comfort"]
		var actor_mood: int = SocialRules.social_mood(actor, target, action_id)
		var target_mood: int = SocialRules.social_mood(target, actor, action_id)
		if friendly and not comfortable:
			actor_mood -= 5
			target_mood -= 5
		if action_id == "bully":
			target_mood -= 8
			actor_mood = 0
		_advance_time(20)
		var affinity_delta: int = (2 if comfortable else -2) if friendly else (-8 if action_id == "bully" else -4)
		NeedRules.change(actor, {"mood": actor_mood, "affinity": affinity_delta})
		NeedRules.change(target, {"mood": target_mood, "affinity": affinity_delta})
		actor["unspoken_minutes"] = 0
		target["unspoken_minutes"] = 0

		# 心理动力处理与证据累积
		if action_id == "comfort" and comfortable:
			PsychodynamicRules.process_social_event(target, actor, "comfort_received", {})
			PsychodynamicRules.update_goals_on_event(actor, "social_success", {"target_actor": target_id, "progress_delta": 4})
			PsychodynamicRules.update_goals_on_event(target, "social_success", {"target_actor": actor_id, "progress_delta": 4})
		elif friendly and comfortable:
			PsychodynamicRules.process_social_event(actor, target, "chat_warm", {})
			PsychodynamicRules.process_social_event(target, actor, "chat_warm", {})
			PsychodynamicRules.update_goals_on_event(actor, "social_success", {"target_actor": target_id, "progress_delta": 2})
			PsychodynamicRules.update_goals_on_event(target, "social_success", {"target_actor": actor_id, "progress_delta": 2})

		_record("%s对%s表达了%s的意图；双方心情变化 %+d / %+d，关系变化 %+d。" % [actor["name"], target["name"], _interaction_name(action_id), actor_mood, target_mood, affinity_delta])
		return true
	if int(actor["affinity"]) < 45 or int(target["affinity"]) < 45:
		_advance_time(5)
		_record("%s想%s%s，但对方没有接受。" % [actor["name"], _interaction_name(action_id), target["name"]])
		PsychodynamicRules.process_social_event(actor, target, "request_rejected", {})
		return false
	_advance_time(10)
	NeedRules.change(actor, {"mood": 4, "affinity": 1})
	NeedRules.change(target, {"mood": 3, "affinity": 1})
	PsychodynamicRules.process_social_event(actor, target, "chat_warm", {})
	PsychodynamicRules.process_social_event(target, actor, "chat_warm", {})
	_record("%s%s%s；双方感到亲近。" % [actor["name"], _interaction_name(action_id), target["name"]])
	return true


func _interaction_name(action_id: String) -> String:
	return {"speak": "对话", "greet": "打招呼", "chat": "闲聊", "confide": "倾诉", "comfort": "安慰", "argue": "争执", "bully": "欺凌", "embrace": "拥抱", "kiss": "亲吻"}.get(action_id, action_id)


func assess_first_impression(observer_id: String, target_id: String) -> int:
	if observer_id == target_id or not actors.has(observer_id) or not actors.has(target_id):
		return 0
	var observer: Dictionary = actors[observer_id]
	var target: Dictionary = actors[target_id]
	if str(observer["life_state"]) != "alive" or str(target["life_state"]) != "alive" or str(observer["location"]) != str(target["location"]):
		return 0
	var impressions: Dictionary = observer["first_impressions"]
	if impressions.has(target_id):
		return int(impressions[target_id])
	var result: int = SocialRules.first_impression(observer, target)
	impressions[target_id] = result
	NeedRules.change(observer, {"affinity": result})
	_record("%s对%s形成初印象：审美、性别倾向与性格偏好使亲近变化 %+d。" % [observer["name"], target["name"], result])
	return result


func move_corpse(actor_id: String, corpse_id: String, destination: String) -> bool:
	if not actors.has(actor_id) or not actors.has(corpse_id):
		return false
	var actor: Dictionary = actors[actor_id]
	var corpse: Dictionary = actors[corpse_id]
	if str(actor["life_state"]) != "alive" or str(corpse["life_state"]) != "dead":
		return false
	if str(actor["location"]) != str(corpse["location"]):
		return false
	var exits: Dictionary = map_world.exits(str(actor["location"]))
	if not exits.has(destination) or not BodyRules.check(actor, "walk").is_empty() or not BodyRules.check(actor, "grasp").is_empty():
		return false
	var origin: String = str(corpse["location"])
	var extra_time: int = 10 + TraitRules.effect(corpse, "external", "corpse_move_extra")
	_place_actor(actor, destination)
	_place_actor(corpse, destination)
	if bed_occupant == corpse_id:
		bed_occupant = ""
		facilities_occupancy["bed"] = ""
	_advance_time(int(exits[destination]) + extra_time)
	_record("%s把%s的遗体从%s搬到%s。" % [actor["name"], corpse["name"], origin, destination])
	return true


func go_to_character(actor_id: String, target_id: String) -> bool:
	if actor_id == target_id or not actors.has(actor_id) or not actors.has(target_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	var destination: String = str(actors[target_id]["location"])
	if str(actor["location"]) == destination:
		return true
	if map_world.route(str(actor["location"]), destination).is_empty():
		return false
	_move(actor, destination)
	return str(actor["location"]) == destination


func butcher_corpse(actor_id: String, corpse_id: String) -> bool:
	if not actors.has(corpse_id):
		return false
	var corpse: Dictionary = actors[corpse_id]
	for part_name in CorpseRules.PARTS:
		if (corpse["remaining_parts"] as Array).has(part_name):
			return remove_corpse_part(actor_id, corpse_id, part_name)
	return false


func remove_corpse_part(actor_id: String, corpse_id: String, part_name: String) -> bool:
	if not actors.has(actor_id) or not actors.has(corpse_id):
		return false
	var actor: Dictionary = actors[actor_id]
	var corpse: Dictionary = actors[corpse_id]
	if str(actor["life_state"]) != "alive" or str(corpse["life_state"]) != "dead":
		return false
	if str(actor["location"]) != str(corpse["location"]) or not (corpse["remaining_parts"] as Array).has(part_name):
		return false
	if not BodyRules.check(actor, "grasp").is_empty():
		return false
	var meat_yield: int = CorpseRules.part_yield(part_name, corpse)
	(corpse["remaining_parts"] as Array).erase(part_name)
	corpse["body_condition"] = "butchered" if (corpse["remaining_parts"] as Array).is_empty() else "partial"
	item_world.spawn("body_part", 1, "room", str(corpse["location"]), {
		"source_id": corpse_id, "source_name": corpse["name"], "part": part_name, "meat_yield": meat_yield,
	})
	_advance_time(30)
	_record("%s从%s的遗体上卸下%s；遗体更残缺，部位留在房间。" % [actor["name"], corpse["name"], part_name])
	return true


func process_body_part(actor_id: String, instance_id: int) -> bool:
	if not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	var part: Dictionary = item_world.get_instance(instance_id)
	if str(actor["life_state"]) != "alive" or str(part.get("item_id", "")) != "body_part":
		return false
	var nearby: bool = str(part["holder_kind"]) == "room" and str(part["holder_id"]) == str(actor["location"])
	var carried: bool = str(part["holder_kind"]) == "actor" and str(part["holder_id"]) == actor_id
	if not nearby and not carried:
		return false
	if not BodyRules.check(actor, "grasp").is_empty():
		return false
	item_world.consume_one(instance_id)
	var metadata: Dictionary = part["metadata"]
	item_world.spawn("raw_meat", int(metadata.get("meat_yield", 1)), "room", str(actor["location"]))
	if str(metadata.get("part", "")) == "躯干":
		item_world.spawn("bone", 1, "room", str(actor["location"]))
	_advance_time(20)
	_record("%s把%s的%s处理成生肉；未经烹饪。" % [actor["name"], metadata["source_name"], metadata["part"]])
	return true


func clean_room(actor_id: String) -> bool:
	if not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive" or _facility_room(actor, "wash").is_empty():
		return false
	if not BodyRules.check(actor, "grasp").is_empty():
		return false
	var waste_id: int = item_world.first("waste", "room", str(actor["location"]))
	if waste_id == -1:
		return false
	item_world.consume_one(waste_id)
	_advance_time(20)
	NeedRules.change(actor, {"hygiene_need": 4, "mood": 2})
	_record("%s清理了%s的一份排泄物；房间环境稍有改善。" % [actor["name"], actor["location"]])
	return true


func _food_counts() -> Dictionary:
	var counts: Dictionary = {}
	for room in map_world.space_ids():
		counts[room] = item_world.count("bread", "room", room)
	return counts


func try_body_action(actor_id: String, action_id: String) -> bool:
	if not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	var reason: String = BodyRules.check(actor, action_id)
	var action_name: String = {
		"stand": "站立", "grasp": "抓握", "oral_eat": "经口进食"
	}.get(action_id, action_id)
	_advance_time(1)
	if not reason.is_empty():
		_record("%s尝试%s失败：%s。" % [actor["name"], action_name, reason])
		return false
	_record("%s可以%s；本次只验证动作门槛。" % [actor["name"], action_name])
	return true


func _choose_actor() -> String:
	var best_id: String = ""
	var best_need: int = -1
	for actor_id in actors:
		var actor: Dictionary = actors[actor_id]
		if str(actor["life_state"]) != "alive" or bool(actor["sleeping"]):
			continue
		var chosen_need: String = _choose_need(actor)
		var score: int = _need_score(actor, chosen_need) if not chosen_need.is_empty() else 0
		if score > best_need:
			best_need = score
			best_id = str(actor_id)
	return best_id


func _choose_need(actor: Dictionary) -> String:
	var best_need: String = ""
	var best_score: int = 59
	for need in NeedRules.NEEDS:
		var score: int = _need_score(actor, need)
		if need == "hunger" and not _crisis_food_available(actor) and item_world.first("bread", "actor", str(actor["id"])) == -1 and ((actor["known_food_rooms"] as Array).is_empty() or not BodyRules.check(actor, "grasp").is_empty()) and minute < int(actor["next_food_search_minute"]):
			score = 0
		if need == "bladder" and minute < int(actor["next_toilet_attempt_minute"]):
			score = 0
		if need == "hygiene_need" and minute < int(actor["next_wash_attempt_minute"]):
			score = 0
		if score > best_score:
			best_score = score
			best_need = need
	var mood_score: int = _need_score(actor, "mood")
	if mood_score > best_score:
		best_need = "mood"
	return best_need


func _need_score(actor: Dictionary, need: String) -> int:
	if need == "mood":
		return 110 - int(actor["mood"])
	return NeedRules.priority(actor, need)


func _should_seek_company(actor: Dictionary) -> bool:
	if int(actor["stress"]) >= 40 or StatusRules.has(actor, "恐惧") or StatusRules.has(actor, "感知失真") or (StatusRules.has(actor, "情绪低落") and int(actor["social_preference"]) <= 0):
		return false
	var other: Dictionary = _other_actor(actor)
	if bool(other["sleeping"]):
		return false
	var social_delay: int = int(actor["unspoken_minutes"]) - int(actor["unentertained_minutes"])
	var willing: bool = int(actor["affinity"]) >= 40 and int(other["affinity"]) >= 40
	return (willing and social_delay >= -int(actor["social_preference"]) * 20) or social_delay >= 60


func _seek_food(actor: Dictionary) -> void:
	var carried_id: int = item_world.first("bread", "actor", str(actor["id"]))
	if carried_id != -1:
		_eat_item(actor, carried_id)
		return
	var known_rooms: Array = actor["known_food_rooms"]
	var room: String = str(known_rooms[0])
	if str(actor["location"]) != room:
		if map_world.route(str(actor["location"]), room).is_empty():
			known_rooms.pop_front()
			_advance_time(5)
			_record("%s得知%s有食物，但找不到通往那里的路，暂时放弃该线索。" % [actor["name"], room])
			return
		_move(actor, room)
		return
	var room_item_id: int = item_world.first("bread", "room", room)
	if room_item_id == -1:
		known_rooms.pop_front()
		_advance_time(5)
		_record("%s发现%s已没有食物，修正了自己的记忆。" % [actor["name"], room])
		return
	if not pick_up_item(str(actor["id"]), room_item_id):
		actor["next_food_search_minute"] = minute + 30


func _eat_item(actor: Dictionary, instance_id: int) -> void:
	var instance: Dictionary = item_world.get_instance(instance_id)
	if instance.is_empty():
		return
	var food: ItemDefinition = item_world.definition(str(instance["item_id"]))
	if food == null or food.category != "food":
		return
	var reason: String = BodyRules.check(actor, "oral_eat")
	if not reason.is_empty():
		_advance_time(5)
		_record("%s想进食，但%s。" % [actor["name"], reason])
		return
	item_world.consume_one(instance_id)
	var enjoyment: int = BodyRules.food_enjoyment(actor, food)
	if food.ingredient_tags.has("人肉"):
		enjoyment += CrisisRules.raw_human_mood(actor)
	
	# 生活习惯加成（Q17）
	var habit_bonus: int = PsychodynamicRules.evaluate_habit(actor, "eat", {})
	enjoyment += habit_bonus

	NeedRules.change(actor, {
		"hunger": -food.hunger_relief,
		"energy_reserve": food.energy_gain,
		"mood": enjoyment,
		"bladder": 10,
		"hygiene_need": food.hygiene_cost,
		"pain": 3 if food.ingredient_tags.has("生肉") else 0,
		"stress": CrisisRules.raw_human_stress(actor) if food.ingredient_tags.has("人肉") else 0,
	})
	_advance_time(15)
	if food.ingredient_tags.has("人肉"):
		_record("%s吃了%s；未经烹饪，口味与人肉禁忌的心情评估为 %+d。" % [actor["name"], food.display_name, enjoyment])
	else:
		var habit_note: String = "（顺应就餐习惯 %+d）" % habit_bonus if habit_bonus > 0 else ""
		_record("%s吃了%s：饥饿缓解，排泄需求上升；口味使心情变化 %+d%s。" % [actor["name"], food.display_name, enjoyment, habit_note])


func _crisis_food_available(actor: Dictionary) -> bool:
	if not CrisisRules.can_eat_raw_human(actor):
		return false
	var actor_id: String = str(actor["id"])
	if item_world.first("raw_meat", "actor", actor_id) != -1 or item_world.first("raw_meat", "room", str(actor["location"])) != -1 or item_world.first("body_part", "room", str(actor["location"])) != -1:
		return true
	var other: Dictionary = _other_actor(actor)
	return str(other["life_state"]) == "dead" and str(other["location"]) == str(actor["location"]) and not (other["remaining_parts"] as Array).is_empty()


func _try_crisis_food(actor: Dictionary) -> bool:
	if not _crisis_food_available(actor):
		return false
	var actor_id: String = str(actor["id"])
	var carried_id: int = item_world.first("raw_meat", "actor", actor_id)
	if carried_id != -1:
		_eat_item(actor, carried_id)
		return true
	var room_id: int = item_world.first("raw_meat", "room", str(actor["location"]))
	if room_id != -1:
		pick_up_item(actor_id, room_id)
		return true
	var part_id: int = item_world.first("body_part", "room", str(actor["location"]))
	if part_id != -1:
		return process_body_part(actor_id, part_id)
	var other: Dictionary = _other_actor(actor)
	return butcher_corpse(actor_id, str(other["id"]))


func _search_for_food(actor: Dictionary) -> void:
	var other: Dictionary = _other_actor(actor)
	if CrisisRules.considers_harming_other(actor, other) and SocialRules.bullying_tendency(actor, other):
		if str(actor["location"]) == str(other["location"]):
			if attack_character(str(actor["id"]), str(other["id"])):
				_record("%s在绝境中对%s动手；敌意和求生压力共同影响了决定。" % [actor["name"], other["name"]])
				return
		else:
			_move(actor, str(other["location"]))
			return
	if not bool(actor["harm_thought_recorded"]) and CrisisRules.considers_harming_other(actor, other):
		actor["harm_thought_recorded"] = true
		_advance_time(10)
		_record("%s在绝境中闪过伤害同伴以求生的念头，但没有付诸行动。" % actor["name"])
		return
	if str(other["life_state"]) != "alive":
		_advance_time(5)
		actor["next_food_search_minute"] = minute + 60
		_record("%s想打听食物，但%s已无法回应。" % [actor["name"], other["name"]])
		return
	if str(actor["location"]) != str(other["location"]):
		_move(actor, str(other["location"]))
		return
	if bool(other["sleeping"]):
		_advance_time(5)
		actor["next_food_search_minute"] = minute + 30
		_record("%s想向%s打听食物，但对方正在休息。" % [actor["name"], other["name"]])
		return
	if not bool(actor["asked_for_food"]):
		actor["asked_for_food"] = true
		_advance_time(10)
		actor["next_food_search_minute"] = minute + 60
		_record("%s向%s打听别的食物来源；对方暂时没有新线索。" % [actor["name"], other["name"]])
		return
	_advance_time(15)
	actor["next_food_search_minute"] = minute + 60
	_record("%s仍然饥饿，在%s寻找其他食物，暂未发现。" % [actor["name"], actor["location"]])


func _other_actor(actor: Dictionary) -> Dictionary:
	return actors["bo" if str(actor["id"]) == "an" else "an"]


func _other_actor_id(actor_id: String) -> String:
	return "bo" if actor_id == "an" else "an"


func _seek_rest(actor: Dictionary) -> void:
	if bool(actor["force_awake"]):
		_advance_time(30)
		_record("%s硬撑着不睡；困倦和睡眠债继续加深。" % actor["name"])
		return
	var bed_room: String = _facility_room(actor, "bed")
	var sofa_room: String = _facility_room(actor, "sofa")
	if bed_room.is_empty() and sofa_room.is_empty():
		_rest(actor, "地面", 45)
		return
	if bool(actor["bed_request_made"]):
		if sofa_room.is_empty():
			_rest(actor, "地面", 45)
		elif str(actor["location"]) != sofa_room:
			_move(actor, sofa_room)
		else:
			_rest(actor, "沙发", 60)
		return
	if bed_room.is_empty():
		if str(actor["location"]) != sofa_room:
			_move(actor, sofa_room)
		else:
			_rest(actor, "沙发", 60)
		return
	if str(actor["location"]) != bed_room:
		_move(actor, bed_room)
		return
	if bed_occupant.is_empty():
		_rest(actor, "床", 60)
		return
	actor["memory_bed_occupied"] = true
	actor["bed_request_made"] = true
	var occupant: Dictionary = actors[bed_occupant]
	_advance_time(5)
	if str(occupant["life_state"]) == "dead":
		_record("%s发现%s的遗体占着床位；遗体不会回应，%s改找沙发。" % [actor["name"], occupant["name"], actor["name"]])
	else:
		_record("%s请求%s让出床位；对方正在休息，没有答应。%s决定改找沙发。" % [actor["name"], occupant["name"], actor["name"]])
		PsychodynamicRules.process_social_event(actor, occupant, "request_rejected", {})


func _seek_toilet(actor: Dictionary) -> void:
	var destination: String = _facility_room(actor, "toilet")
	if destination.is_empty():
		_advance_time(15)
		actor["next_toilet_attempt_minute"] = minute + 60
		_record("%s找不到厕所，只能暂时忍耐。" % actor["name"])
		return
	if str(actor["location"]) != destination:
		_move(actor, destination)
		return

	# 检查卫生间占用（Q07设施争用与等待）
	var occ: String = str(facilities_occupancy.get("toilet", ""))
	if not occ.is_empty() and occ != str(actor["id"]):
		if int(actor["bladder"]) >= 85:
			_record("%s憋闷难耐，急迫地敲卫生间门催促；%s正在里面使用。" % [actor["name"], actors[occ]["name"]])
			_advance_time(3)
		else:
			_record("%s看到卫生间已被%s占用，决定在门外稍作等待。" % [actor["name"], actors[occ]["name"]])
			actor["next_toilet_attempt_minute"] = minute + 10
			_advance_time(5)
		return

	facilities_occupancy["toilet"] = str(actor["id"])
	NeedRules.change(actor, {"bladder": -75, "hygiene_need": 8, "mood": 4})
	_advance_time(12)
	facilities_occupancy["toilet"] = ""
	_record("%s使用了卫生间：排泄需求下降，卫生需求略微上升，心情放松。" % actor["name"])


func _seek_wash(actor: Dictionary) -> void:
	var destination: String = _facility_room(actor, "wash")
	if destination.is_empty():
		_advance_time(15)
		actor["next_wash_attempt_minute"] = minute + 90
		_record("%s找不到清洁用水，暂时无法洗净身体。" % actor["name"])
		return
	if str(actor["location"]) != destination:
		_move(actor, destination)
		return

	var occ: String = str(facilities_occupancy.get("wash", ""))
	if not occ.is_empty() and occ != str(actor["id"]):
		_record("%s发现洗浴设施正由%s使用，稍候再来。" % [actor["name"], actors[occ]["name"]])
		actor["next_wash_attempt_minute"] = minute + 15
		_advance_time(5)
		return

	facilities_occupancy["wash"] = str(actor["id"])
	_advance_time(15)
	facilities_occupancy["wash"] = ""

	var habit_bonus: int = PsychodynamicRules.evaluate_habit(actor, "wash", {})
	NeedRules.change(actor, {"hygiene_need": -65, "mood": 5 + habit_bonus, "fatigue": 2})
	if habit_bonus > 0:
		_record("%s顺应生活习惯清洁了身体：卫生需求下降，心情舒畅（习惯加成 %+d）。" % [actor["name"], habit_bonus])
	else:
		_record("%s清洁了身体：卫生需求下降，心情好转，但稍感疲劳。" % actor["name"])


func _seek_entertainment(actor: Dictionary) -> void:
	var book_id: int = item_world.first("book", "actor", str(actor["id"]))
	if book_id != -1:
		_advance_time(25)
		NeedRules.change(actor, {"mood": item_world.definition("book").mood_gain})
		actor["unentertained_minutes"] = 0
		_record("%s读了随身的故事书：得到娱乐，书仍留在身上。" % actor["name"])
		return
	var destination: String = _facility_room(actor, "radio")
	if destination.is_empty():
		_advance_time(30)
		actor["unentertained_minutes"] = 0
		NeedRules.change(actor, {"mood": 1})
		_record("%s在%s独自回想往事，勉强转移了注意力。" % [actor["name"], actor["location"]])
		return
	if str(actor["location"]) != destination:
		_move(actor, destination)
		return
	var room_book_id: int = item_world.first("book", "room", destination)
	if room_book_id != -1 and BodyRules.check(actor, "grasp").is_empty():
		pick_up_item(str(actor["id"]), room_book_id)
		return
	_advance_time(25)
	NeedRules.change(actor, {"mood": 10})
	actor["unentertained_minutes"] = 0
	_record("%s在%s听收音机：得到娱乐，心情变好；独处的时间仍在累积。" % [actor["name"], destination])


func _seek_company(actor: Dictionary) -> void:
	var other: Dictionary = _other_actor(actor)
	if str(other["life_state"]) == "dead":
		if str(actor["location"]) != str(other["location"]):
			_move(actor, str(other["location"]))
		else:
			interact_with_character(str(actor["id"]), str(other["id"]), "speak")
		return
	if bool(other["sleeping"]):
		_advance_time(5)
		_record("%s想找%s交流，但对方正在休息。" % [actor["name"], other["name"]])
		return

	# NPC 主动发出约定邀请（Q18）
	if appointments.is_empty() and str(actor["id"]) == "bo" and int(actor["affinity"]) >= 45:
		create_invitation("bo", "an", "dine", "客厅", 30)
		return

	if str(actor["location"]) != str(other["location"]):
		_move(actor, str(other["location"]))
		return

	var rel: Dictionary = (actor.get("relations", {}) as Dictionary).get(str(other["id"]), {})
	var stage: int = int(rel.get("cycle_stage", 0))
	if stage >= 2:
		_advance_time(10)
		rel["negative_evidence"] = int(rel.get("negative_evidence", 0)) + 1
		actor["unspoken_minutes"] = maxi(0, int(actor["unspoken_minutes"]) - 20)
		NeedRules.change(actor, {"mood": -2, "stress": 2})
		NeedRules.change(other, {"mood": -2, "stress": 1})
		var psycho: Dictionary = actor.get("psychodynamics", {})
		psycho["current_interpretation"] = "%s感到气氛疏离，更加确信对方难以靠近。" % actor["name"]
		_record("%s处于心理防备阶段，对%s态度克制冷淡；对方退开，气氛显得疏离（固化冷淡循环）。" % [actor["name"], other["name"]])
		return
	elif stage == 1:
		_advance_time(15)
		rel["negative_evidence"] = int(rel.get("negative_evidence", 0)) + 1
		actor["unspoken_minutes"] = maxi(0, int(actor["unspoken_minutes"]) - 30)
		NeedRules.change(actor, {"mood": 0, "affinity": 0})
		NeedRules.change(other, {"mood": 0, "affinity": 0})
		var psycho: Dictionary = actor.get("psychodynamics", {})
		psycho["current_interpretation"] = "%s保持着观望与防备心防。" % actor["name"]
		_record("%s试探性地走向%s，言语间带着防备退缩，保持着客气距离。" % [actor["name"], other["name"]])
		return

	var action_id: String = "chat"
	if SocialRules.bullying_tendency(actor, other):
		action_id = "bully"
	elif int(other["mood"]) <= 35 and (actor["personality_keywords"] as Array).has("热心"):
		action_id = "comfort"
	elif int(actor["affinity"]) >= 65 and int(actor["unspoken_minutes"]) >= 90:
		action_id = "confide"
	interact_with_character(str(actor["id"]), str(other["id"]), action_id)


func create_invitation(inviter_id: String, invitee_id: String, activity: String, location: String, delay_minutes: int = 30) -> Dictionary:
	var appt := {
		"id": next_appointment_id,
		"inviter": inviter_id,
		"invitee": invitee_id,
		"activity": activity,
		"location": location,
		"time": minute + delay_minutes,
		"status": "pending",
		"reason": "",
	}
	next_appointment_id += 1
	appointments.append(appt)
	_record("%s向%s主动发出约定邀请：%d分钟后在%s共同%s。" % [
		actors[inviter_id]["name"], actors[invitee_id]["name"], delay_minutes, location,
		"就餐" if activity == "dine" else "闲聊"
	])
	return appt


func player_respond_invitation(appointment_id: int, accept: bool) -> bool:
	for appt in appointments:
		if int(appt["id"]) == appointment_id and str(appt["status"]) == "pending":
			if not player_actor_id.is_empty() and str(appt["invitee"]) != player_actor_id:
				return false
			var inviter: Dictionary = actors[appt["inviter"]]
			var invitee: Dictionary = actors[appt["invitee"]]
			if accept:
				appt["status"] = "accepted"
				_record("%s接受了%s的邀请，双方定好稍后在%s碰面。" % [invitee["name"], inviter["name"], appt["location"]])
			else:
				appt["status"] = "rejected"
				_record("%s拒绝了%s的邀请。" % [invitee["name"], inviter["name"]])
				PsychodynamicRules.process_social_event(inviter, invitee, "request_rejected", {})
			return true
	return false


func _check_appointments() -> void:
	for appt in appointments:
		if str(appt["status"]) != "accepted":
			continue
		if minute >= int(appt["time"]):
			var inviter: Dictionary = actors[appt["inviter"]]
			var invitee: Dictionary = actors[appt["invitee"]]
			var loc: String = str(appt["location"])
			var inviter_here: bool = (str(inviter["location"]) == loc and str(inviter["life_state"]) == "alive" and not bool(inviter["sleeping"]))
			var invitee_here: bool = (str(invitee["location"]) == loc and str(invitee["life_state"]) == "alive" and not bool(invitee["sleeping"]))

			if inviter_here and invitee_here:
				if str(appt["activity"]) == "dine":
					var food_id: int = item_world.first("bread", "room", loc)
					if food_id == -1:
						food_id = item_world.first("bread", "actor", str(inviter["id"]))
					if food_id == -1:
						food_id = item_world.first("bread", "actor", str(invitee["id"]))
					if food_id == -1:
						food_id = item_world.first("bread", "room", "厨房")
					
					if food_id != -1:
						item_world.consume_one(food_id)
						_advance_time(15)
						NeedRules.change(inviter, {"hunger": -30, "mood": 6, "affinity": 4})
						NeedRules.change(invitee, {"hunger": -30, "mood": 6, "affinity": 4})
						appt["status"] = "completed"
						_record("约定达成：%s与%s在%s如期赴约并共同就餐；生活经历增进了双方的信任与亲近。" % [inviter["name"], invitee["name"], loc])
						PsychodynamicRules.process_social_event(inviter, invitee, "appointment_kept", {})
						PsychodynamicRules.process_social_event(invitee, inviter, "appointment_kept", {})
						PsychodynamicRules.update_goals_on_event(inviter, "social_success", {"target_actor": str(invitee["id"]), "progress_delta": 5})
						PsychodynamicRules.update_goals_on_event(invitee, "social_success", {"target_actor": str(inviter["id"]), "progress_delta": 5})
					else:
						appt["status"] = "broken"
						appt["reason"] = "no_food"
						_record("约定受阻：%s与%s在%s如期碰面，但没有可用的食物，未能完成共同就餐。" % [inviter["name"], invitee["name"], loc])
				else:
					_advance_time(15)
					appt["status"] = "completed"
					_record("约定达成：%s与%s在%s如期赴约；生活经历增进了双方的信任与亲近。" % [inviter["name"], invitee["name"], loc])
					PsychodynamicRules.process_social_event(inviter, invitee, "appointment_kept", {})
					PsychodynamicRules.process_social_event(invitee, inviter, "appointment_kept", {})
					NeedRules.change(inviter, {"mood": 6, "affinity": 4})
					NeedRules.change(invitee, {"mood": 6, "affinity": 4})
					PsychodynamicRules.update_goals_on_event(inviter, "social_success", {"target_actor": str(invitee["id"]), "progress_delta": 5})
					PsychodynamicRules.update_goals_on_event(invitee, "social_success", {"target_actor": str(inviter["id"]), "progress_delta": 5})
			else:
				var missing_id: String = appt["inviter"] if not inviter_here else appt["invitee"]
				var present_id: String = appt["invitee"] if not inviter_here else appt["inviter"]
				var missing: Dictionary = actors[missing_id]
				var present: Dictionary = actors[present_id]

				var emergency: bool = (
					str(missing["life_state"]) != "alive"
					or int(missing["hunger"]) >= 90
					or int(missing["pain"]) >= 40
					or int(missing["sleep_debt_minutes"]) >= 900
				)
				if emergency:
					appt["status"] = "broken"
					appt["reason"] = "emergency"
					_record("%s未能按时赴约，但因突发身体紧迫危机，对方表示体谅。" % missing["name"])
					PsychodynamicRules.process_social_event(present, missing, "appointment_broken_emergency", {})
				else:
					appt["status"] = "broken"
					appt["reason"] = "unexcused"
					_record("%s无故未能赴约；%s在%s独自等待，深感失望。" % [missing["name"], present["name"], loc])
					PsychodynamicRules.process_social_event(present, missing, "appointment_broken_unexcused", {})


func _move(actor: Dictionary, destination: String) -> bool:
	var reason: String = BodyRules.check(actor, "walk")
	if not reason.is_empty():
		_advance_time(5)
		_record("%s想去%s，但无法移动：%s。" % [actor["name"], destination, reason])
		return false
	var origin: String = str(actor["location"])
	var path: Array[String] = map_world.route(origin, destination)
	if path.size() < 2:
		_advance_time(5)
		_record("%s找不到从%s通往%s的路。" % [actor["name"], origin, destination])
		return false
	var next_space: String = path[1]
	var exits: Dictionary = map_world.exits(origin)
	if not exits.has(next_space):
		return operate_boundary(str(actor["id"]), map_world.boundary_between(origin, next_space), "open")
	_place_actor(actor, next_space)
	_advance_time(int(exits[next_space]))
	_record("%s从%s走到%s。" % [actor["name"], origin, next_space])
	return true


func _place_actor(actor: Dictionary, destination: String) -> void:
	spatial_events.append({"type": "ActorMoved", "actor_id": actor["id"], "from_space": actor["location"], "to_space": destination, "minute": minute})
	actor["location"] = destination
	if bed_occupant == str(actor["id"]) and not map_world.has_facility(destination, "bed"):
		bed_occupant = ""
		facilities_occupancy["bed"] = ""


func _facility_room(actor: Dictionary, facility_kind: String) -> String:
	var origin: String = str(actor["location"])
	if map_world.has_facility(origin, facility_kind):
		return origin
	for room in map_world.space_ids():
		if map_world.has_facility(room, facility_kind) and not map_world.route(origin, room).is_empty():
			return room
	return ""


func _rest(actor: Dictionary, place: String, duration: int) -> void:
	var facility: String = {"床": "bed", "沙发": "sofa"}.get(place, "")
	if not facility.is_empty():
		var occupant: String = str(facilities_occupancy.get(facility, ""))
		if not occupant.is_empty() and occupant != str(actor["id"]):
			_record("%s发现%s已被占用，暂时无法休息。" % [actor["name"], place])
			return
		facilities_occupancy[facility] = str(actor["id"])
	if place == "床":
		bed_occupant = str(actor["id"])
	var started_at: int = minute
	actor["sleeping"] = true
	actor["sleep_until"] = minute + duration
	actor["current_action"] = {"type": "sleep", "duration": duration, "remaining_minutes": duration, "facility": facility, "target": "", "data": {}}
	while minute < started_at + duration and bool(actor["sleeping"]) and str(actor["life_state"]) == "alive":
		_advance_time(1)
		if not bool(actor["sleeping"]) or str(actor["life_state"]) != "alive":
			break
		for other_id in actors:
			if other_id == str(actor["id"]):
				continue
			var other: Dictionary = actors[other_id]
			if str(other["life_state"]) != "alive" or bool(other["sleeping"]):
				continue
			var need: String = _choose_need(other)
			if not need.is_empty():
				_perform_autonomous_turn(other)
				break
	var slept: int = minute - started_at
	if str(actor["life_state"]) == "alive" and str(facilities_occupancy.get(facility, "")) == str(actor["id"]):
		facilities_occupancy[facility] = ""
	actor["current_action"] = {"type": "idle", "duration": 0, "remaining_minutes": 0, "facility": "", "target": "", "data": {}}
	if str(actor["life_state"]) == "alive":
		if place == "地面":
			NeedRules.change(actor, {"pain": 3, "mood": -2})
		var rest_text: String = "地面蜷缩休息" if place == "地面" else "%s休息" % place
		_record("%s在%s了%d分钟%s。" % [actor["name"], rest_text, slept, "，睡眠被打断" if slept < duration else "，疲劳减轻"])


func wake_up(actor_id: String, reason: String) -> bool:
	if not actors.has(actor_id):
		return false
	var actor: Dictionary = actors[actor_id]
	if str(actor["life_state"]) != "alive" or not bool(actor.get("sleeping", false)):
		return false
	actor["sleeping"] = false
	actor["sleep_until"] = minute
	actor["current_action"] = {"type": "idle", "duration": 0, "remaining_minutes": 0, "facility": "", "target": "", "data": {}}
	for kind in facilities_occupancy:
		if str(facilities_occupancy[kind]) == actor_id:
			facilities_occupancy[kind] = ""
	if bed_occupant == actor_id:
		bed_occupant = ""
	if str(facilities_occupancy.get("bed", "")) == actor_id:
		facilities_occupancy["bed"] = ""
	_record("%s醒来了：%s。" % [actor["name"], reason])
	return true


func _advance_time(duration: int) -> void:
	var started_at: int = minute
	minute += duration
	for actor_id in actors:
		var actor: Dictionary = actors[actor_id]
		if str(actor["life_state"]) != "alive":
			continue
		StatusRules.tick(actor, duration)
		var sleeping_minutes: int = 0
		if bool(actor["sleeping"]):
			sleeping_minutes = mini(duration, maxi(0, int(actor["sleep_until"]) - started_at))
		var consequences: Dictionary = NeedRules.advance(actor, duration, sleeping_minutes)
		if int(consequences["incontinence_count"]) > 0:
			item_world.spawn("waste", int(consequences["incontinence_count"]), "room", str(actor["location"]))
			var other: Dictionary = _other_actor(actor)
			if str(other["life_state"]) == "alive" and _can_see_space(str(other["location"]), str(actor["location"])) and not bool(other["sleeping"]):
				var shame: int = maxi(0, 10 - TraitRules.effect(actor, "internal", "shame_reduction"))
				NeedRules.change(actor, {"mood": -shame, "stress": int(shame / 2)})
				NeedRules.change(other, {"mood": -3 - int(TraitRules.effect(other, "internal", "hygiene_priority_bonus") / 3), "stress": 3})
				_record("%s目睹了%s的失控；当事人感到难堪，旁观者也受到影响。" % [other["name"], actor["name"]])
			_record("%s没能憋住，排泄失控%d次；卫生、心情和应激受到影响。" % [actor["name"], int(consequences["incontinence_count"])])
			if bool(actor["sleeping"]):
				wake_up(str(actor_id), "因排泄失控惊醒")
		if bool(consequences["stress_onset"]):
			_record("%s因迫切的身体需求进入应激状态。" % actor["name"])
		if int(consequences["hp_damage"]) > 0:
			damage_actor(str(actor_id), int(consequences["hp_damage"]), "营养耗尽")
			if bool(actor["sleeping"]):
				wake_up(str(actor_id), "因身体剧痛衰竭惊醒")
		if str(actor["life_state"]) != "alive":
			continue
		if int(actor["sleep_debt_minutes"]) >= 480:
			StatusRules.apply(actor, "困倦", 90)
		if int(actor["sleep_debt_minutes"]) >= 720:
			StatusRules.apply(actor, "恍惚", 90)
		if int(actor["sleep_debt_minutes"]) >= 1200:
			StatusRules.apply(actor, "感知失真", 90)
		if bool(consequences["low_mood_onset"]):
			StatusRules.apply(actor, "情绪低落", 120)
			_record("%s心情跌入极低区间，行动和交流意愿受到影响。" % actor["name"])
		if bool(consequences["microsleep"]):
			actor["sleeping"] = true
			actor["sleep_until"] = minute + 30
			_record("%s睡眠债过高，因极度困倦短暂失去清醒状态。" % actor["name"])
		if bool(actor["sleeping"]) and minute >= int(actor["sleep_until"]):
			wake_up(str(actor_id), "完成本次休息")
	_apply_room_environment(duration)
	_observe_corpses()


func _apply_room_environment(duration: int) -> void:
	for actor_id in actors:
		var actor: Dictionary = actors[actor_id]
		if str(actor["life_state"]) != "alive":
			continue
		var waste_count: int = item_world.count("waste", "room", str(actor["location"]))
		if waste_count == 0:
			actor["environment_minutes"] = 0
			continue
		var total: int = int(actor["environment_minutes"]) + duration
		actor["environment_minutes"] = total % 20
		var units: int = int(total / 20)
		if units > 0:
			var sensitivity: int = 1 + int(TraitRules.effect(actor, "internal", "hygiene_priority_bonus") / 10)
			NeedRules.change(actor, {"hygiene_need": units * waste_count, "mood": -units * waste_count * sensitivity, "stress": units * waste_count})


func _observe_corpses() -> void:
	for observer_id in actors:
		var observer: Dictionary = actors[observer_id]
		if str(observer["life_state"]) != "alive" or bool(observer["sleeping"]):
			continue
		for corpse_id in actors:
			if corpse_id == observer_id:
				continue
			var corpse: Dictionary = actors[corpse_id]
			if not _can_see_space(str(observer["location"]), str(corpse["location"])) or str(corpse["life_state"]) != "dead":
				continue
			var seen: Dictionary = observer["seen_corpse_damage"]
			var score: int = CorpseRules.fear_score(observer, corpse)
			var new_fear: int = score - int(seen.get(corpse_id, 0))
			if new_fear <= 0:
				continue
			seen[corpse_id] = score
			NeedRules.change(observer, {"mood": -new_fear, "stress": new_fear})
			StatusRules.apply(observer, "恐惧", 120, maxi(1, int(score / 8)))
			_record("%s看到%s的遗体%s，恐惧加深。" % [observer["name"], corpse["name"], "更加残缺" if CorpseRules.damage_level(corpse) > 0 else ""])


func _can_see_space(origin: String, target: String) -> bool:
	if origin == target:
		return true
	var boundary_id: String = map_world.boundary_between(origin, target)
	return not boundary_id.is_empty() and bool(map_world.channels(boundary_id).get("visual", false))


func _record(message: String) -> void:
	events.append("第%d天 %s  %s" % [int(minute / 1440) + 1, time_text(), message])


# 玩家手动指令接口（Q23）
func player_travel(destination: String) -> bool:
	if player_actor_id.is_empty():
		return false
	return travel_to(player_actor_id, destination)


func player_eat(instance_id: int = -1) -> bool:
	if not _can_act(player_actor_id):
		return false
	var actor: Dictionary = actors[player_actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	if instance_id == -1:
		instance_id = item_world.first("bread", "actor", player_actor_id)
		if instance_id == -1:
			instance_id = item_world.first("bread", "room", str(actor["location"]))
	if instance_id == -1:
		_record("%s身旁没有找到可吃的食物。" % actor["name"])
		return false
	var item: Dictionary = item_world.get_instance(instance_id)
	if item.is_empty():
		return false
	var accessible: bool = (str(item["holder_kind"]) == "actor" and str(item["holder_id"]) == player_actor_id) or (str(item["holder_kind"]) == "room" and str(item["holder_id"]) == str(actor["location"]))
	var food: ItemDefinition = item_world.definition(str(item["item_id"]))
	if not accessible or food == null or food.category != "food" or not BodyRules.check(actor, "oral_eat").is_empty():
		_record("%s无法食用该物品：食物不在身边或口部不可用。" % actor["name"])
		return false
	if str(item["holder_kind"]) == "room" and not BodyRules.check(actor, "grasp").is_empty():
		_record("%s无法拿取身旁的食物。" % actor["name"])
		return false
	_eat_item(actor, instance_id)
	return true


func player_toilet() -> bool:
	if not _can_act(player_actor_id):
		return false
	var actor: Dictionary = actors[player_actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	_seek_toilet(actor)
	return true


func player_wash() -> bool:
	if not _can_act(player_actor_id):
		return false
	var actor: Dictionary = actors[player_actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	_seek_wash(actor)
	return true


func player_rest(place: String = "床", duration: int = 60) -> bool:
	if duration < 1 or duration > 1440 or place not in ["床", "沙发", "地面"]:
		return false
	if not _can_act(player_actor_id):
		return false
	var actor: Dictionary = actors[player_actor_id]
	if str(actor["life_state"]) != "alive":
		return false
	if place == "床":
		if not map_world.has_facility(str(actor["location"]), "bed"):
			_record("%s当前位置没有床铺。" % actor["name"])
			return false
		if not bed_occupant.is_empty() and bed_occupant != player_actor_id:
			_record("%s发现床已被%s占用，无法使用。" % [actor["name"], actors[bed_occupant]["name"]])
			return false
	elif place == "沙发":
		if not map_world.has_facility(str(actor["location"]), "sofa"):
			_record("%s当前位置没有沙发。" % actor["name"])
			return false
	var facility: String = {"床": "bed", "沙发": "sofa"}.get(place, "")
	if not facility.is_empty() and str(facilities_occupancy.get(facility, "")) not in ["", player_actor_id]:
		return false
	_rest(actor, place, duration)
	return true
