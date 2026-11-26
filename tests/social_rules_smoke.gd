extends SceneTree

const SOCIAL_RULES = preload("res://scripts/social_rules.gd")

var _failed := false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var observer := {
		"gender": "女",
		"attracted_to": ["女"],
		"beauty": 50,
		"aesthetic_likes": {"可爱娇小": 3},
		"aesthetic_dislikes": {"粗鲁": 3},
		"personality_keywords": ["善良"],
		"mbti": "ISTJ",
		"internal_traits": [],
		"affinity": 20,
		"mood": 60,
		"unspoken_minutes": 0,
		"social_preference": 0,
	}
	var target := {
		"gender": "女",
		"beauty": 70,
		"aesthetic_tags": ["可爱娇小"],
		"personality_keywords": ["善良"],
		"mbti": "ENFP",
		"affinity": 20,
		"mood": 30,
	}
	var target_without_attraction: Dictionary = target.duplicate(true)
	target_without_attraction["gender"] = "男"
	var liked_impression: int = SOCIAL_RULES.first_impression(observer, target)
	var other_gender_impression: int = SOCIAL_RULES.first_impression(observer, target_without_attraction)
	_assert(liked_impression > other_gender_impression, "attraction, matching style, and favorable keywords should improve first impression")

	var same_profile: Dictionary = target.duplicate(true)
	same_profile["mbti"] = "INTJ"
	_assert(SOCIAL_RULES.first_impression(observer, same_profile) == liked_impression, "MBTI alone must not change first impression")
	var observer_before: Dictionary = observer.duplicate(true)
	var target_before: Dictionary = target.duplicate(true)
	SOCIAL_RULES.first_impression(observer, target)
	_assert(observer == observer_before and target == target_before, "scoring helpers must not mutate character dictionaries")

	var talkative := {"affinity": 60, "social_preference": 2, "unspoken_minutes": 240, "mood": 60}
	var reserved := {"affinity": 60, "social_preference": -2, "unspoken_minutes": 0, "mood": 60}
	var conversation_partner := {"affinity": 60, "mood": 30}
	_assert(
		SOCIAL_RULES.social_mood(talkative, conversation_partner, "chat") > SOCIAL_RULES.social_mood(reserved, conversation_partner, "chat"),
		"talkative characters should gain more from conversation after isolation"
	)
	_assert(
		SOCIAL_RULES.social_mood(talkative, conversation_partner, "argue") < SOCIAL_RULES.social_mood(reserved, conversation_partner, "argue"),
		"talkative characters should be more affected by conflict"
	)
	_assert(SOCIAL_RULES.social_mood(talkative, conversation_partner, "unknown") == 0, "unknown actions should have no mood effect")

	var biased_actor := {
		"internal_traits": ["眼控"],
		"aesthetic_dislikes": {"凌乱": 3},
		"affinity": 20,
		"mood": 20,
	}
	var aversive_target := {"beauty": 70, "aesthetic_tags": ["凌乱"]}
	_assert(SOCIAL_RULES.bullying_tendency(biased_actor, aversive_target), "all four bullying tendency conditions should trigger")
	var ordinary_actor := biased_actor.duplicate(true)
	ordinary_actor.erase("internal_traits")
	_assert(not SOCIAL_RULES.bullying_tendency(ordinary_actor, aversive_target), "ordinary characters should not trigger bullying tendency")
	var recovered_actor := biased_actor.duplicate(true)
	recovered_actor["mood"] = 60
	_assert(not SOCIAL_RULES.bullying_tendency(recovered_actor, aversive_target), "good mood should block bullying tendency")
	var liked_target := {"beauty": 70, "aesthetic_tags": ["端庄"]}
	_assert(not SOCIAL_RULES.bullying_tendency(biased_actor, liked_target), "without an appearance aversion, bullying tendency should remain false")

	if _failed:
		push_error("SOCIAL_RULES_SMOKE_FAILED")
		quit(1)
	else:
		print("SOCIAL_RULES_SMOKE_OK")
		quit(0)

func _assert(condition: bool, message: String) -> void:
	if condition:
		return
	_failed = true
	push_error("SOCIAL_RULES_SMOKE_FAILED: " + message)
