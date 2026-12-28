class_name LevelScoringSystem
## حساب نسبة ترتيب الغرفة: الموضع 60% والاتجاه 25% والقرب من (جدار/فيش/نافذة) 15%
## مع خصم 10% لكل قطعة تسد الباب أو الممر.

const PASS := 50.0
const TWO_STARS := 80.0
const THREE_STARS := 95.0
const FULL_DISTANCE := 0.3
const ZERO_DISTANCE := 1.3
const FULL_ANGLE := 15.0
const ZERO_ANGLE := 90.0
const BLOCK_PENALTY := 10.0


static func stars_for(percent: float) -> int:
	if percent >= THREE_STARS:
		return 3
	if percent >= TWO_STARS:
		return 2
	return 1 if percent >= PASS else 0


## يرجع {percent, stars, passed, matches: [{target, item, score}], blocking: [item]}
static func evaluate(level: LevelData, items: Array) -> Dictionary:
	var pairs := []
	for t in level.targets.size():
		for item in items:
			if item.data.id == level.targets[t].id:
				pairs.append({"t": t, "item": item, "score": score_item(level, level.targets[t], item)})
	# القطع المتشابهة: نبدأ بأفضل تطابق حتى لا تُحسب قطعة مرتين
	pairs.sort_custom(func(a, b): return a.score > b.score)
	var matches := []
	for t in level.targets.size():
		matches.append({"target": level.targets[t], "item": null, "score": 0.0})
	var used := {}
	for p in pairs:
		if matches[p.t].item == null and not used.has(p.item):
			matches[p.t].item = p.item
			matches[p.t].score = p.score
			used[p.item] = true

	var total := 0.0
	for m in matches:
		total += m.score
	var percent := 100.0 * total / maxi(1, matches.size())
	var blocking := blocking_items(level, items)
	percent = clampf(percent - blocking.size() * BLOCK_PENALTY, 0.0, 100.0)
	return {"percent": percent, "stars": stars_for(percent), "passed": percent >= PASS,
		"matches": matches, "blocking": blocking}


static func score_item(level: LevelData, target: Dictionary, item: FurnitureItem) -> float:
	if int(target.get("level", 0)) != item.level:
		return 0.0
	var distance := Vector2(item.position.x, item.position.z).distance_to(Vector2(target.x, target.z))
	var place := clampf(inverse_lerp(ZERO_DISTANCE, FULL_DISTANCE, distance), 0.0, 1.0)
	if place <= 0.0:
		return 0.0
	# قطعة المكتب يجب أن تكون فوق سطح وليست على الأرض
	if item.data.mount == "surface" and item.position.y - item.level * 2.7 < 0.2:
		place *= 0.3
	var turn := 1.0
	var symmetry := item.data.symmetry
	if symmetry > 0.0:
		var diff := fposmod(item.rot - float(target.rot), symmetry)
		diff = minf(diff, symmetry - diff)
		turn = clampf(inverse_lerp(ZERO_ANGLE, FULL_ANGLE, diff), 0.0, 1.0)
	var near := 1.0 if anchor_ok(level, str(target.get("anchor", "")), item) else 0.0
	return place * 0.6 + (turn * 0.25 + near * 0.15) * (1.0 if place > 0.5 else place)


static func anchor_ok(level: LevelData, anchor: String, item: FurnitureItem) -> bool:
	var f := item.footprint()
	var center := f.get_center()
	match anchor:
		"wall":
			return minf(minf(f.position.x, level.room.x - f.end.x), minf(f.position.y, level.room.y - f.end.y)) <= 0.25
		"window":
			return center.distance_to(Vector2(level.window_x + level.window_width / 2, 0)) <= 1.2
		"socket":
			for s in level.sockets:
				if center.distance_to(s) <= 1.0:
					return true
			return false
	return true


static func blocking_items(level: LevelData, items: Array) -> Array:
	var result := []
	for item in items:
		if item.data.mount != "floor" or item.level != 0:
			continue
		var f: Rect2 = item.footprint().grow(-0.04)
		for zone in level.clear_zones:
			if f.intersects(zone):
				result.append(item)
				break
	return result
