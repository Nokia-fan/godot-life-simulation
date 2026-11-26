extends SceneTree

var failures: int = 0


func _initialize() -> void:
	var simulation := LifeSimulation.new()
	var an: Dictionary = simulation.actors["an"]
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 90
	an["hygiene_need"] = 0
	an["mood"] = 70
	simulation.step()
	simulation.step()
	var state: Dictionary = simulation.snapshot()
	_expect(str(state["actors"]["an"]["location"]) == "卫生间", "排泄需求引导角色去卫生间")
	_expect(int(state["actors"]["an"]["bladder"]) < 90, "如厕降低排泄需求")
	_expect(int(state["actors"]["an"]["hygiene_need"]) > 0, "如厕增加卫生需求")

	simulation.reset()
	an = simulation.actors["an"]
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 0
	an["hygiene_need"] = 85
	an["mood"] = 70
	simulation.step()
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["hygiene_need"]) < 85, "清洁降低卫生需求")
	_expect(int(state["actors"]["an"]["mood"]) > 70, "清洁也改善心情")

	simulation.reset()
	an = simulation.actors["an"]
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 0
	an["hygiene_need"] = 0
	an["mood"] = 40
	an["unentertained_minutes"] = 80
	an["unspoken_minutes"] = 10
	simulation.step()
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["mood"]) > 40, "娱乐改善心情")
	_expect(int(state["actors"]["an"]["unentertained_minutes"]) == 0, "娱乐刷新活动经历")
	_expect(not state["actors"]["an"].has("boredom"), "娱乐不另设数值需求")

	simulation.reset()
	an = simulation.actors["an"]
	var bo: Dictionary = simulation.actors["bo"]
	an["location"] = "卧室"
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 0
	an["hygiene_need"] = 0
	an["mood"] = 40
	an["unentertained_minutes"] = 0
	an["unspoken_minutes"] = 80
	bo["sleeping"] = false
	bo["hunger"] = 0
	bo["fatigue"] = 0
	bo["bladder"] = 0
	bo["hygiene_need"] = 0
	bo["mood"] = 70
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["mood"]) > 40, "交流改善发起者心情")
	_expect(int(state["actors"]["bo"]["mood"]) > 70, "交流也影响对方心情")
	_expect(int(state["actors"]["an"]["affinity"]) > 50, "舒适交流增进亲近")
	_expect(int(state["actors"]["an"]["unspoken_minutes"]) == 0, "交流刷新双方的交谈经历")

	simulation.reset()
	an = simulation.actors["an"]
	bo = simulation.actors["bo"]
	an["location"] = "卧室"
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 0
	an["hygiene_need"] = 75
	an["mood"] = 20
	an["unentertained_minutes"] = 0
	an["unspoken_minutes"] = 80
	bo["sleeping"] = false
	bo["hunger"] = 0
	bo["fatigue"] = 0
	bo["bladder"] = 0
	bo["hygiene_need"] = 75
	bo["mood"] = 70
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["affinity"]) < 50, "卫生差时交流可能损伤亲近")

	simulation.reset()
	an = simulation.actors["an"]
	bo = simulation.actors["bo"]
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 0
	an["hygiene_need"] = 0
	an["mood"] = 40
	an["affinity"] = 10
	an["unentertained_minutes"] = 30
	an["unspoken_minutes"] = 80
	bo["sleeping"] = false
	bo["hunger"] = 0
	bo["fatigue"] = 0
	bo["bladder"] = 0
	bo["hygiene_need"] = 0
	bo["mood"] = 70
	simulation.step()
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["unentertained_minutes"]) == 0, "亲近较低时优先独自娱乐")
	_expect(int(state["actors"]["an"]["unspoken_minutes"]) > 80, "独自娱乐不等于已经交流")

	simulation.reset()
	an = simulation.actors["an"]
	an["hunger"] = 0
	an["fatigue"] = 0
	an["bladder"] = 0
	an["hygiene_need"] = 0
	an["mood"] = 60
	an["unentertained_minutes"] = 60
	an["unspoken_minutes"] = 60
	simulation.step()
	state = simulation.snapshot()
	_expect(int(state["actors"]["an"]["mood"]) < 60, "久未娱乐与交流会逐渐降低心情")

	if failures == 0:
		print("needs_smoke: PASS")
	quit(0 if failures == 0 else 1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("needs_smoke: %s" % message)
