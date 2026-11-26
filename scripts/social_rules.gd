extends RefCounted
class_name SocialRules

## Pure, deterministic social scoring helpers for character dictionaries.
## affinity and mood use 0..100; social_preference uses a small signed -5..5 scale.
## No method mutates either input dictionary.

const _ACTION_MOOD: Dictionary = {
	"greet": 1,
	"chat": 3,
	"confide": 3,
	"comfort": 3,
	"argue": -4,
	"bully": -8,
}

const _KEYWORD_IMPRESSION: Dictionary = {
	"善良": 3,
	"热心": 2,
	"温柔": 2,
	"诚实": 2,
	"幽默": 2,
	"体贴": 2,
	"可靠": 2,
	"勇敢": 1,
	"自私": -3,
	"傲慢": -3,
	"刻薄": -3,
	"粗鲁": -3,
	"欺凌": -4,
	"冷漠": -2,
	"狡猾": -2,
	"控制欲强": -2,
}

const _APPEARANCE_BIAS_TRAITS: Array[String] = [
	"外貌至上", "外貌至上主义者", "外貌主义", "外貌歧视", "外貌优先",
	"颜控", "眼控", "颜值控", "重颜值", "外貌中心",
]


## Rates an observer's immediate impression of a target, clamped to -30..30.
## Visual preferences are observer-specific; attraction is a bonus only when the
## target's gender is explicitly included (or the observer uses a wildcard).
## Recognized personality keywords add a small general first-impression signal.
## MBTI is intentionally ignored: it does not encode moral or social value.
static func first_impression(observer: Dictionary, target: Dictionary) -> int:
	var score := 0
	var beauty := clampi(_int_value(target.get("beauty", 50), 50), 0, 100)
	score += int(round((float(beauty) - 50.0) / 10.0))

	var likes := _dictionary_field(observer, "aesthetic_likes")
	var dislikes := _dictionary_field(observer, "aesthetic_dislikes")
	var target_tags := _array_field(target, "aesthetic_tags")
	var seen_tags: Dictionary = {}
	var aesthetic_score := 0
	for raw_tag in target_tags:
		var tag := str(raw_tag).strip_edges()
		if tag.is_empty() or seen_tags.has(tag):
			continue
		seen_tags[tag] = true
		if likes.has(tag):
			aesthetic_score += mini(_preference_strength(likes[tag]), 5)
		if dislikes.has(tag):
			aesthetic_score -= mini(_preference_strength(dislikes[tag]), 5)
	score += clampi(aesthetic_score, -12, 12)

	if _is_attracted_to(observer, target):
		score += 5

	var keyword_score := 0
	var keyword_likes: Dictionary = _dictionary_field(observer, "personality_likes")
	var keyword_dislikes: Dictionary = _dictionary_field(observer, "personality_dislikes")
	var seen_keywords: Dictionary = {}
	for raw_keyword in _array_field(target, "personality_keywords"):
		var keyword := str(raw_keyword).strip_edges()
		if keyword.is_empty() or seen_keywords.has(keyword):
			continue
		seen_keywords[keyword] = true
		keyword_score += int(_KEYWORD_IMPRESSION.get(keyword, 0))
		keyword_score += _preference_strength(keyword_likes[keyword]) if keyword_likes.has(keyword) else 0
		keyword_score -= _preference_strength(keyword_dislikes[keyword]) if keyword_dislikes.has(keyword) else 0
	score += clampi(keyword_score, -8, 8)
	return clampi(score, -30, 30)


## Returns the deterministic mood delta for actor after one social action.
## Positive social preference amplifies conversation gains and losses. Longer
## isolation adds a capped need bonus to friendly contact and a capped penalty
## to conflict. Affinity represents each character's regard in this pair; the
## mean of both values is used when both are present.
static func social_mood(actor: Dictionary, other: Dictionary, action_id: String) -> int:
	var action := action_id.strip_edges().to_lower()
	if action == "speak":
		action = "chat"
	if not _ACTION_MOOD.has(action):
		return 0

	var delta := int(_ACTION_MOOD[action])
	var relation := int(round((
		clampf(float(_int_value(actor.get("affinity", 50), 50)), 0.0, 100.0)
		+ clampf(float(_int_value(other.get("affinity", 50), 50)), 0.0, 100.0)
	) / 2.0))
	if action in ["greet", "chat", "confide", "comfort"]:
		delta += int(round(float(relation - 50) / 25.0))
	elif action == "argue":
		# Arguments sting more when the relationship matters to the actor.
		delta -= int(round(float(maxi(relation - 50, 0)) / 25.0))

	if action == "comfort" and _int_value(other.get("mood", 50), 50) <= 35:
		delta += 2
	var mbti: String = str(actor.get("mbti", ""))
	if mbti.length() == 4 and action in ["greet", "chat"] and mbti.begins_with("E"):
		delta += 1
	if mbti.length() == 4 and action == "confide" and mbti.begins_with("I"):
		delta += 1
	if mbti.length() == 4 and action == "comfort" and mbti.substr(2, 1) == "F":
		delta += 1
	if action == "comfort" and "热心" in _array_field(actor, "personality_keywords"):
		delta += 1
	if action == "argue" and _int_value(actor.get("mood", 50), 50) <= 30:
		delta -= 1

	var preference := float(clampi(_int_value(actor.get("social_preference", 0)), -5, 5))
	if "健谈" in _array_field(actor, "internal_traits"):
		preference += 2.0
	var impact_factor := clampf(1.0 + preference / 10.0, 0.5, 1.7)
	delta = int(round(float(delta) * impact_factor))

	var unspoken_minutes := maxi(0, _int_value(actor.get("unspoken_minutes", 0)))
	var social_need := mini(4, int(round(
		float(maxi(0, unspoken_minutes - 60)) / 60.0
		* maxf(preference, 0.0) / 5.0
	)))
	if action in ["greet", "chat", "confide", "comfort"]:
		delta += social_need
	elif action in ["argue", "bully"]:
		delta -= social_need
	return delta


## Whether actor is predisposed to bully this target in the current state.
## All four gates are required: a recognized appearance-bias trait, a specific
## appearance aversion (a disliked tag or beauty <= 30), affinity <= 30, and
## mood <= 25. This keeps ordinary dislike or a bad mood alone from triggering it.
static func bullying_tendency(actor: Dictionary, target: Dictionary) -> bool:
	if not _has_appearance_bias(actor):
		return false
	if _int_value(actor.get("affinity", 50), 50) > 30:
		return false
	if _int_value(actor.get("mood", 50), 50) > 25:
		return false
	if not _has_appearance_aversion(actor, target):
		return false
	return true


static func _is_attracted_to(observer: Dictionary, target: Dictionary) -> bool:
	var gender := str(target.get("gender", "")).strip_edges()
	if gender.is_empty():
		return false
	for raw_preference in _array_field(observer, "attracted_to"):
		var preference := str(raw_preference).strip_edges()
		if preference == gender:
			return true
		if preference.to_lower() in ["*", "any", "all"] or preference in ["不限", "任何", "任何性别", "所有性别"]:
			return true
	return false


static func _has_appearance_bias(actor: Dictionary) -> bool:
	for raw_trait in _array_field(actor, "internal_traits"):
		var trait_name := str(raw_trait).strip_edges()
		if trait_name in _APPEARANCE_BIAS_TRAITS:
			return true
	return false


static func _has_appearance_aversion(actor: Dictionary, target: Dictionary) -> bool:
	var dislikes := _dictionary_field(actor, "aesthetic_dislikes")
	for raw_tag in _array_field(target, "aesthetic_tags"):
		var tag := str(raw_tag).strip_edges()
		if dislikes.has(tag) and _preference_strength(dislikes[tag]) >= 2:
			return true
	return _int_value(target.get("beauty", 50), 50) <= 30


static func _dictionary_field(character: Dictionary, field_name: String) -> Dictionary:
	var value: Variant = character.get(field_name, {})
	return value if value is Dictionary else {}


static func _array_field(character: Dictionary, field_name: String) -> Array:
	var value: Variant = character.get(field_name, [])
	return value if value is Array else []


static func _preference_strength(value: Variant) -> int:
	return clampi(absi(_int_value(value)), 0, 5)


static func _int_value(value: Variant, fallback: int = 0) -> int:
	if value is int:
		return value
	if value is float:
		return int(round(value))
	if value is String:
		if value.is_valid_int():
			return int(value)
		if value.is_valid_float():
			return int(round(float(value)))
	return fallback
