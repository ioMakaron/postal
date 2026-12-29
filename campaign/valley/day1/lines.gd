extends RefCounted
## Day one in Valley. The caller owns progression, cargo condition and payment.
const Chapter = preload("res://campaign/dialogue/lines.gd")

static func _line(who: String, text: String, answers: Array = []) -> Dictionary:
	return {"speaker": who, "text": text, "portrait": Chapter.FACES.get(who, ""), "answers": answers}

# The chapter panel stores a compulsory reply as a one-item choice. In Valley
# it is a normal spoken exchange so a delivery cannot end in the middle of it.
static func _exchange(rows: Array) -> Array:
	var result := []
	for row in rows:
		result.append(_line(row.speaker, row.text))
		if row.answers.size() == 1:
			result.append(_line(Chapter.PLAYER, row.answers[0]))
			result.append(_line(row.speaker, row.responses[0]))
	return result

static func _questions() -> Dictionary:
	var choices: Array = Chapter.morning(1)[3].answers.duplicate()
	choices.append("Спасибо, всё понятно.")
	return _line(Chapter.POST, "Что ещё хотите узнать?", choices)

static func scene(key: String) -> Array:
	match key:
		"arrival":
			return [Chapter.arrival()[0]]
		"phone":
			return [
				_line("Сохранённое объявление", "На почту требуются курьеры. Сдельная оплата, жильё и транспорт предоставляем. Можно без опыта. Возьмём и двоих. Обращаться к Валентине Петровне."),
			]
		"directions":
			return [Chapter.arrival()[1], _line("Прохожий", "Идите по дороге прямо, у развилки сверните налево. Там синий деревянный дом с вывеской «Почта».")]
		"hire":
			var lines := Chapter.morning(1).slice(0, 3)
			lines.append(_line(Chapter.POST, "Получаете заказы, развозите по адресам, вечером сдаёте отчёт. Оплата зависит от количества доставок и состояния груза."))
			lines.append(_line(Chapter.POST, "Разобьёте что-нибудь — вычтем часть оплаты. Потеряете — за эту посылку не заплатим. Бензин за свой счёт, но на первое время бак полный."))
			lines.append(_questions())
			return lines
		"questions":
			return [_questions()]
		"q0", "q1", "q2", "q3":
			return [_line(Chapter.POST, Chapter.morning(1)[3].responses[int(key.right(1))])]
		"keys":
			return [
				_line(Chapter.POST, "Вот ключи от домика, карта и документы. Домик сразу за почтой. Располагайтесь, потом загляните в гараж."),
			]
		"home":
			return [
				_line(Chapter.PLAYER, "Две кровати, шкаф, на кухне чайник. Даже радио есть. Телефон пока поставлю на зарядку."),
			]
		"garage":
			return _exchange([Chapter.morning(1)[4]])
		"orders":
			return [
				_line(Chapter.POST, "На Центральную, 8 — письма. На Лесную, 14 — продукты. А вот эти запчасти дяде Васе в мастерскую."),
				Chapter.morning(1)[5],
			]
		"mail":
			return _exchange(Chapter.recipient(1, "Центральная, 8", 1.0))
		"food", "food_damaged":
			return _exchange(Chapter.recipient(1, "Лесная, 14", 1.0 if key == "food" else 0.99))
		"workshop":
			var lines := _exchange(Chapter.recipient(1, "Мастерская", 1.0))
			lines.append(_line(Chapter.MECHANIC, "Запишите мой номер. Если что, звоните прямо в мастерскую."))
			return lines
		"report", "report_damaged":
			return Chapter.evening(1, key == "report")
		"sleep":
			return [_line(Chapter.PLAYER, "Ну вот и первый день. Пора спать.")]
	push_error("Unknown Valley day one scene: " + key)
	return []
