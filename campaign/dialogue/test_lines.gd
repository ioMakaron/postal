extends SceneTree

const Lines := preload("res://campaign/dialogue/lines.gd")
const Manifest := preload("res://campaign/progression/manifest.gd")
var failures := 0

func check(ok: bool, slot: String) -> void:
	if not ok:
		failures += 1
		push_error(slot)

func inspect(rows: Array) -> void:
	for row in rows:
		check(row.text.length() > 0 and row.speaker.length() > 0, "Empty row")
		check(row.portrait in ["", "zina", "borya", "semyonych"], "Unexpected portrait key")
		check(row.answers is Array, "Missing answer list")
		if row.has("responses"):
			check(row.responses.size() == row.answers.size(), "Mismatched responses")
			for reply in row.responses:
				check(reply is String and not reply.is_empty(), "Missing response")
		for term in ["аномали", "петл", "тишин", "завершение главы"]:
			check(not JSON.stringify(row).to_lower().contains(term), "Spoiler in dialogue")

func _initialize() -> void:
	inspect(Lines.arrival())
	check(Lines.morning(1)[0].portrait == "zina", "Manager portrait")
	check(Lines.recipient(1, "Мастерская", 1)[0].portrait == "borya", "Mechanic portrait")
	check(Lines.recipient(1, "Лесная, 14", .8).size() > Lines.recipient(1, "Лесная, 14", 1).size(), "Damage response")
	check(Lines.morning(1)[3].responses.size() == 4, "Questions on day one")
	check(Lines.morning(2)[0].answers.size() == 3, "Morning choices")
	check(Lines.morning(4, false) != Lines.morning(4), "Day four reaction")
	check(Lines.evening(4, true).size() > Lines.evening(4, false).size(), "Compliment")
	check(Lines.recipient(2, "Магазин", 1, true) != Lines.recipient(2, "Магазин", 1), "Late delivery")
	for day in range(1, 7):
		check(not Lines.morning(day).is_empty(), "Morning")
		inspect(Lines.morning(day))
		inspect(Lines.evening(day, true))
		inspect(Lines.evening(day, false))
		var encounters := 0
		for order in Manifest.for_day(day):
			var rows := Lines.recipient(day, order.address, 1)
			if rows:
				encounters += 1
				inspect(rows)
		for place in ["Мастерская", "Сияние", "Магазин", "Река", "Улица", "Возвращение"]:
			inspect(Lines.visit(day, place))
		check(encounters == [3, 3, 3, 3, 1, 0][day - 1], "Unexpected encounters on day %d" % day)
	print("Story dialogue failures ", failures)
	quit(int(failures > 0))
