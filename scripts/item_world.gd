class_name ItemWorld
extends RefCounted

const BREAD: ItemDefinition = preload("res://data/items/bread.tres")
const BOOK: ItemDefinition = preload("res://data/items/book.tres")
const RAW_MEAT: ItemDefinition = preload("res://data/items/raw_meat.tres")
const BONE: ItemDefinition = preload("res://data/items/bone.tres")
const BODY_PART: ItemDefinition = preload("res://data/items/body_part.tres")
const WASTE: ItemDefinition = preload("res://data/items/waste.tres")

var instances: Dictionary = {}
var next_instance_id: int = 1


func reset() -> void:
	instances.clear()
	next_instance_id = 1


func definition(item_id: String) -> ItemDefinition:
	match item_id:
		"bread":
			return BREAD
		"book":
			return BOOK
		"raw_meat":
			return RAW_MEAT
		"bone":
			return BONE
		"body_part":
			return BODY_PART
		"waste":
			return WASTE
	return null


func get_instance(instance_id: int) -> Dictionary:
	return (instances.get(instance_id, {}) as Dictionary).duplicate(true)


func spawn(item_id: String, quantity: int, holder_kind: String, holder_id: String, metadata: Dictionary = {}) -> int:
	var item: ItemDefinition = definition(item_id)
	if item == null or quantity < 1 or quantity > item.max_stack or holder_id.is_empty():
		return -1
	if holder_kind not in ["room", "actor"]:
		return -1
	var instance_id: int = next_instance_id
	next_instance_id += 1
	instances[instance_id] = {
		"instance_id": instance_id,
		"item_id": item_id,
		"quantity": quantity,
		"holder_kind": holder_kind,
		"holder_id": holder_id,
		"metadata": metadata.duplicate(true),
	}
	return instance_id


func first(item_id: String, holder_kind: String, holder_id: String) -> int:
	for instance_id in instances:
		var instance: Dictionary = instances[instance_id]
		if str(instance["item_id"]) == item_id and str(instance["holder_kind"]) == holder_kind and str(instance["holder_id"]) == holder_id:
			return int(instance_id)
	return -1


func count(item_id: String, holder_kind: String, holder_id: String) -> int:
	var total: int = 0
	for instance in instances.values():
		if str(instance["item_id"]) == item_id and str(instance["holder_kind"]) == holder_kind and str(instance["holder_id"]) == holder_id:
			total += int(instance["quantity"])
	return total


func transfer_one(instance_id: int, holder_kind: String, holder_id: String) -> int:
	if not instances.has(instance_id) or holder_id.is_empty() or holder_kind not in ["room", "actor"]:
		return -1
	var instance: Dictionary = instances[instance_id]
	if int(instance["quantity"]) == 1:
		instance["holder_kind"] = holder_kind
		instance["holder_id"] = holder_id
		return instance_id
	instance["quantity"] = int(instance["quantity"]) - 1
	return spawn(str(instance["item_id"]), 1, holder_kind, holder_id, instance.get("metadata", {}))


func consume_one(instance_id: int) -> bool:
	if not instances.has(instance_id):
		return false
	var instance: Dictionary = instances[instance_id]
	if int(instance["quantity"]) == 1:
		instances.erase(instance_id)
	else:
		instance["quantity"] = int(instance["quantity"]) - 1
	return true


func snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for instance in instances.values():
		var view: Dictionary = instance.duplicate(true)
		view["display_name"] = definition(str(instance["item_id"])).display_name
		if str(instance["item_id"]) == "body_part":
			view["display_name"] = "%s的%s" % [instance["metadata"].get("source_name", "未知角色"), instance["metadata"].get("part", "身体部位")]
		result.append(view)
	return result


func restore_state(saved_items: Array) -> bool:
	var restored: Dictionary = {}
	var next_id: int = 1
	for entry in saved_items:
		if not entry is Dictionary:
			return false
		var item: Dictionary = entry
		if not item.get("instance_id") is int or not item.get("quantity") is int or not item.get("metadata") is Dictionary:
			return false
		var item_definition: ItemDefinition = definition(str(item.get("item_id", "")))
		var instance_id: int = int(item["instance_id"])
		if item_definition == null or instance_id < 1 or restored.has(instance_id):
			return false
		if int(item["quantity"]) < 1 or int(item["quantity"]) > item_definition.max_stack:
			return false
		if str(item.get("holder_kind", "")) not in ["room", "actor"] or str(item.get("holder_id", "")).is_empty():
			return false
		var instance: Dictionary = item.duplicate(true)
		instance.erase("display_name")
		restored[instance_id] = instance
		next_id = maxi(next_id, instance_id + 1)
	instances = restored
	next_instance_id = next_id
	return true
