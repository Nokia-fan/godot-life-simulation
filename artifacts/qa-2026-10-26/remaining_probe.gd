extends SceneTree

func _initialize() -> void:
	var findings: Array = []
	var sim := LifeSimulation.new()
	sim.set_player_control("an", false)
	sim.wake_up("bo", "fixture")
	sim._place_actor(sim.actors["bo"], "厨房")
	sim.actors["bo"]["hunger"] = 95
	sim.player_rest("沙发", 60)
	var r1_resolved: bool = (sim.snapshot()["food_portions_by_room"]["厨房"] == 0 and sim.actors["bo"]["hunger"] < 95)
	findings.append({"id":"QA-R1", "status":"RESOLVED" if r1_resolved else "OPEN", "case":"NPC during player rest", "npc_hunger":sim.actors["bo"]["hunger"], "bread_remaining":sim.snapshot()["food_portions_by_room"]["厨房"]})

	sim = LifeSimulation.new()
	sim.wake_up("bo", "fixture")
	sim._place_actor(sim.actors["bo"], "客厅")
	var goal_before: Array = sim.actors["an"]["personal_goals"].duplicate(true)
	sim.interact_with_character("an", "bo", "comfort")
	var r2_resolved: bool = (goal_before != sim.actors["an"]["personal_goals"])
	findings.append({"id":"QA-R2", "status":"RESOLVED" if r2_resolved else "OPEN", "case":"goal after successful social event", "goal_unchanged":goal_before == sim.actors["an"]["personal_goals"]})

	sim = LifeSimulation.new()
	sim.wake_up("bo", "fixture")
	sim._place_actor(sim.actors["bo"], "客厅")
	sim.item_world.reset()
	var appt: Dictionary = sim.create_invitation("bo", "an", "dine", "客厅", 20)
	sim.player_respond_invitation(int(appt["id"]), true)
	sim.minute = int(appt["time"])
	var before_hunger: int = int(sim.actors["an"]["hunger"])
	var before_time: int = sim.minute
	sim._check_appointments()
	var r3_resolved: bool = (sim.appointments[0]["status"] != "completed")
	findings.append({"id":"QA-R3", "status":"RESOLVED" if r3_resolved else "OPEN", "case":"dine appointment without food", "status_after":sim.appointments[0]["status"], "elapsed":sim.minute-before_time, "hunger_change":int(sim.actors["an"]["hunger"])-before_hunger})

	var stages: Array = []
	for stage in [0, 2]:
		sim = LifeSimulation.new()
		sim.wake_up("bo", "fixture")
		sim._place_actor(sim.actors["bo"], "客厅")
		sim.actors["an"]["relations"]["bo"]["cycle_stage"] = stage
		sim._seek_company(sim.actors["an"])
		stages.append({"stage":stage, "last_event":sim.events.back()})
	var r4_resolved: bool = (stages[0]["last_event"] != stages[1]["last_event"])
	findings.append({"id":"QA-R4", "status":"RESOLVED" if r4_resolved else "OPEN", "case":"relationship stages produce identical social behavior", "results":stages, "identical":stages[0]["last_event"]==stages[1]["last_event"]})
	var file := FileAccess.open("res://artifacts/qa-2026-10-26/remaining.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(findings,"\t"))
	file.close()
	print(JSON.stringify(findings))
	quit()
