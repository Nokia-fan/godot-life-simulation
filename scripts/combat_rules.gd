class_name CombatRules
extends RefCounted


static func roll_dice(notation: String, rng: RandomNumberGenerator) -> int:
	var pieces: PackedStringArray = notation.to_lower().split("d")
	if pieces.size() != 2 or not pieces[0].is_valid_int() or not pieces[1].is_valid_int():
		return 0
	var count: int = int(pieces[0])
	var sides: int = int(pieces[1])
	if count < 1 or count > 20 or sides < 2 or sides > 100:
		return 0
	var total: int = 0
	for index in range(count):
		total += rng.randi_range(1, sides)
	return total


static func resolve(attacker: Dictionary, defender: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var die: int = rng.randi_range(1, 20)
	var attack_total: int = die + int(attacker.get("attack_bonus", 0)) - (3 if StatusRules.has(attacker, "感知失真") else 0)
	var defense: int = int(defender.get("defense", 10))
	var hit: bool = die == 20 or (die != 1 and attack_total >= defense)
	var damage: int = 0
	if hit:
		damage = roll_dice(str(attacker.get("damage_dice", "1d6")), rng)
		if die == 20:
			damage += roll_dice(str(attacker.get("damage_dice", "1d6")), rng)
	return {"hit": hit, "damage": damage, "roll": die, "total": attack_total, "critical": die == 20}
