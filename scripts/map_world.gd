class_name MapWorld
extends RefCounted

const HOME: MapDefinition = preload("res://data/maps/home.tres")

const ENVIRONMENT_ORDER: Array[String] = [
	"space:living_room", "space:kitchen", "space:bedroom", "space:bathroom", "space:room",
	"space:street", "space:storage", "env:indoors", "env:outdoors", "env:daylight", "env:dim",
	"env:quiet", "env:basement", "env:broken_glass", "env:wall_hole", "env:closed_door"
]
const ENVIRONMENT_PHRASES: Dictionary = {
	"space:living_room": "这里是起居空间",
	"space:kitchen": "这里是厨房",
	"space:bedroom": "这里是卧室",
	"space:bathroom": "这里是卫生间",
	"space:room": "这里是一间房间",
	"space:street": "这里是住宅外的街道",
	"space:storage": "这里是地下储藏空间",
	"env:indoors": "周围是室内环境",
	"env:outdoors": "周围是户外环境",
	"env:daylight": "日光明亮",
	"env:dim": "室内光线昏暗",
	"env:quiet": "周围很安静",
	"env:basement": "这里位于地下室",
	"env:broken_glass": "地上散落着碎玻璃",
	"env:wall_hole": "隔墙上破开一个洞",
	"env:closed_door": "前门关着"
}

var boundary_states: Dictionary = {}
var known_views: Dictionary = {}
var event_log: Array[Dictionary] = []


func _init() -> void:
	reset()


func reset() -> void:
	boundary_states.clear()
	for boundary_id in boundary_ids():
		var boundary: Dictionary = HOME.boundaries[boundary_id]
		boundary_states[boundary_id] = str(boundary.get("initial_phase", "open"))
	known_views.clear()
	event_log.clear()


func space_ids() -> Array[String]:
	var result: Array[String] = []
	for space_id in HOME.spaces.keys():
		result.append(str(space_id))
	return result


func get_space(space_id: String) -> Dictionary:
	var space: Dictionary = HOME.spaces.get(space_id, {})
	return space.duplicate(true)


func facilities_in(space: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for facility in HOME.facilities.values():
		if str(facility.get("space", "")) == space:
			result.append(facility.duplicate(true))
	return result


func has_facility(space: String, kind: String) -> bool:
	for facility in HOME.facilities.values():
		if str(facility.get("space", "")) == space and str(facility.get("facility_kind", "")) == kind:
			return true
	return false


func boundary_ids() -> Array[String]:
	var result: Array[String] = []
	for boundary_id in HOME.boundaries.keys():
		result.append(str(boundary_id))
	return result


func get_boundary(boundary_id: String) -> Dictionary:
	var boundary: Dictionary = HOME.boundaries.get(boundary_id, {})
	return boundary.duplicate(true)


func channels(boundary_id: String) -> Dictionary:
	var boundary: Dictionary = HOME.boundaries.get(boundary_id, {})
	if boundary.is_empty():
		return {"visual": false, "passage": false}
	var phase: String = boundary_phase(boundary_id)
	var visual: bool = bool(boundary.get("visual", false))
	if str(boundary.get("facility_type", "")) == "door":
		visual = phase == "open" or phase == "broken"
	elif phase == "broken":
		visual = bool(boundary.get("broken_visual", true))
	return {"visual": visual, "passage": phase == "open" or phase == "broken"}


func boundary_phase(boundary_id: String) -> String:
	return str(boundary_states.get(boundary_id, ""))


func exits(space: String, allow_closed_doors: bool = false) -> Dictionary:
	var result: Dictionary = {}
	if not HOME.spaces.has(space):
		return result
	for boundary_id in boundary_ids():
		var boundary: Dictionary = HOME.boundaries[boundary_id]
		var phase: String = boundary_phase(boundary_id)
		var passable: bool = bool(channels(boundary_id).get("passage", false))
		if not passable and allow_closed_doors and phase == "closed" and str(boundary.get("facility_type", "")) == "door" and not bool(boundary.get("locked", false)):
			passable = true
		if not passable:
			continue
		var from_space: String = str(boundary.get("from_space", ""))
		var to_space: String = str(boundary.get("to_space", ""))
		var target: String = ""
		if from_space == space:
			target = to_space
		elif to_space == space and bool(boundary.get("bidirectional", false)):
			target = from_space
		if target.is_empty() or not HOME.spaces.has(target):
			continue
		var travel_minutes: int = int(boundary.get("travel_minutes", 0))
		if not result.has(target) or travel_minutes < int(result[target]):
			result[target] = travel_minutes
	return result


func route(origin: String, destination: String, allow_closed_doors: bool = true) -> Array[String]:
	var result: Array[String] = []
	if not HOME.spaces.has(origin) or not HOME.spaces.has(destination):
		return result
	if origin == destination:
		result.append(origin)
		return result

	var distances: Dictionary = {origin: 0}
	var previous: Dictionary = {}
	var pending: Array[String] = space_ids()
	while not pending.is_empty():
		var current: String = ""
		var current_distance: int = 2147483647
		for candidate in pending:
			if distances.has(candidate) and int(distances[candidate]) < current_distance:
				current = candidate
				current_distance = int(distances[candidate])
		if current.is_empty():
			break
		pending.erase(current)
		if current == destination:
			break
		var current_exits: Dictionary = exits(current, allow_closed_doors)
		for target_variant in current_exits.keys():
			var target: String = str(target_variant)
			if not pending.has(target):
				continue
			var candidate_distance: int = current_distance + int(current_exits[target])
			if not distances.has(target) or candidate_distance < int(distances[target]):
				distances[target] = candidate_distance
				previous[target] = current
	if not distances.has(destination):
		return result

	var step: String = destination
	while true:
		result.push_front(step)
		if step == origin:
			break
		if not previous.has(step):
			return []
		step = str(previous[step])
	return result


func boundary_between(origin: String, destination: String) -> String:
	for boundary_id in boundary_ids():
		var boundary: Dictionary = HOME.boundaries[boundary_id]
		var from_space: String = str(boundary.get("from_space", ""))
		var to_space: String = str(boundary.get("to_space", ""))
		if from_space == origin and to_space == destination:
			return boundary_id
		if to_space == origin and from_space == destination and bool(boundary.get("bidirectional", false)):
			return boundary_id
	return ""


func change_boundary(boundary_id: String, action: String) -> bool:
	if not HOME.boundaries.has(boundary_id):
		return false
	var boundary: Dictionary = HOME.boundaries[boundary_id]
	var phase: String = boundary_phase(boundary_id)
	var facility_type: String = str(boundary.get("facility_type", ""))
	var next_phase: String = ""
	if action == "open" and facility_type == "door" and phase == "closed":
		next_phase = "open"
	elif action == "close" and facility_type == "door" and phase == "open":
		next_phase = "closed"
	elif action == "break" and bool(boundary.get("breakable", false)) and phase != "broken":
		next_phase = "broken"
	if next_phase.is_empty():
		return false
	if not (boundary.get("allowed_phases", []) as Array).has(next_phase):
		return false
	event_log.append({
		"type": "boundary_changed",
		"target": boundary_id,
		"action": action,
		"from_phase": phase,
		"to_phase": next_phase,
	})
	boundary_states[boundary_id] = next_phase
	return true


func observable_views(space: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not HOME.spaces.has(space):
		return result
	for view_id in HOME.exterior_views.keys():
		var view: Dictionary = HOME.exterior_views[view_id]
		if (view.get("visible_from", []) as Array).has(space):
			var view_copy: Dictionary = view.duplicate(true)
			view_copy["id"] = str(view_id)
			result.append(view_copy)
	return result


func discover_views(viewer_id: String, space: String) -> Array[Dictionary]:
	var discovered: Array[Dictionary] = []
	if viewer_id.is_empty() or not HOME.spaces.has(space):
		return discovered
	var viewer_known: Array = known_views.get(viewer_id, [])
	for view in observable_views(space):
		var view_id: String = str(view.get("id", ""))
		if view_id.is_empty() or viewer_known.has(view_id):
			continue
		viewer_known.append(view_id)
		known_views[viewer_id] = viewer_known
		event_log.append({"type": "view_discovered", "target": view_id, "action": "observe", "viewer_id": viewer_id, "space": space})
		view["id"] = view_id
		discovered.append(view)
	return discovered


func render_environment(tags: Array) -> String:
	var present: Dictionary = {}
	for tag_variant in tags:
		var tag: String = str(tag_variant)
		if ENVIRONMENT_PHRASES.has(tag):
			present[tag] = true
	var phrases: Array[String] = []
	for tag in ENVIRONMENT_ORDER:
		if present.has(tag):
			phrases.append(str(ENVIRONMENT_PHRASES[tag]))
			present.erase(tag)
	if phrases.is_empty():
		return ""
	return "；".join(phrases) + "。"


func snapshot() -> Dictionary:
	return {
		"hierarchy": HOME.hierarchy.duplicate(true),
		"spaces": HOME.spaces.duplicate(true),
		"facilities": HOME.facilities.duplicate(true),
		"boundaries": HOME.boundaries.duplicate(true),
		"boundary_states": boundary_states.duplicate(true),
		"connectors": _active_connectors(),
		"exterior_views": HOME.exterior_views.duplicate(true),
		"known_views": known_views.duplicate(true),
		"event_log": event_log.duplicate(true),
	}


func restore_state(state: Dictionary) -> bool:
	var raw_states: Variant = state.get("boundary_states", null)
	var raw_known_views: Variant = state.get("known_views", null)
	var raw_event_log: Variant = state.get("event_log", null)
	if not raw_states is Dictionary or not raw_known_views is Dictionary or not raw_event_log is Array:
		return false
	var saved_states: Dictionary = raw_states
	if saved_states.size() != HOME.boundaries.size():
		return false
	var restored_states: Dictionary = {}
	for boundary_id in boundary_ids():
		if not saved_states.has(boundary_id):
			return false
		var phase: String = str(saved_states[boundary_id])
		var boundary: Dictionary = HOME.boundaries[boundary_id]
		if not (boundary.get("allowed_phases", []) as Array).has(phase):
			return false
		restored_states[boundary_id] = phase
	for boundary_id_variant in saved_states.keys():
		if not HOME.boundaries.has(str(boundary_id_variant)):
			return false

	var saved_known_views: Dictionary = raw_known_views
	var restored_known_views: Dictionary = {}
	for viewer_id_variant in saved_known_views.keys():
		var viewer_id: String = str(viewer_id_variant)
		var saved_view_ids: Variant = saved_known_views[viewer_id_variant]
		if viewer_id.is_empty() or not saved_view_ids is Array:
			return false
		var restored_view_ids: Array[String] = []
		for view_id_variant in saved_view_ids:
			var view_id: String = str(view_id_variant)
			if not HOME.exterior_views.has(view_id) or restored_view_ids.has(view_id):
				return false
			restored_view_ids.append(view_id)
		restored_known_views[viewer_id] = restored_view_ids

	var restored_events: Array[Dictionary] = []
	for event_variant in raw_event_log:
		if not event_variant is Dictionary:
			return false
		restored_events.append((event_variant as Dictionary).duplicate(true))

	boundary_states = restored_states
	known_views = restored_known_views
	event_log = restored_events
	return true


func _active_connectors() -> Dictionary:
	var result: Dictionary = {}
	for boundary_id in boundary_ids():
		if not bool(channels(boundary_id).get("passage", false)) or not HOME.connectors.has(boundary_id):
			continue
		result[boundary_id] = (HOME.connectors[boundary_id] as Dictionary).duplicate(true)
	return result
