extends RefCounted
## One row per physical shipment. The code, unlike the address, is stable.
## Columns: code, description, destination, kg, base roubles, handling.
const DAYS := [
	[
		["mail", "Корреспонденция", "Центральная, 8", 0.3, 80, "paper"],
		["food", "Продукты", "Лесная, 14", 6.0, 250, "food"],
		["parts", "Запчасти", "Мастерская", 12.0, 420, ""],
	],
	[
		["mail", "Корреспонденция", "Соседняя деревня", 1.2, 180, "paper"],
		["dairy", "Молочные продукты", "Магазин", 8.0, 450, "perishable"],
		["lamp", "Настольная лампа", "Частный дом", 3.0, 320, "fragile"],
		["feed", "Комбикорм", "Ферма", 20.0, 650, ""],
		["tools", "Инструменты", "Лесничество", 9.0, 580, ""],
		["effects", "Личные вещи", "Дом у реки", 5.0, 380, ""],
	],
	[
		["registered", "Заказное письмо", "Северная окраина", 0.1, 180, "personal"],
		["clothes", "Одежда", "Деревня за рекой", 7.0, 420, ""],
		["electric", "Электрические детали", "Насосная станция", 14.0, 680, ""],
		["glass", "Стеклянная посуда", "Жилой дом", 5.0, 390, "fragile"],
		["potatoes", "Картофель", "Магазин", 25.0, 550, ""],
		["supplies", "Хозяйственные принадлежности", "Лесничество", 8.0, 460, ""],
	],
	[
		["radio", "Радиоприёмник", "Частный дом", 4.0, 480, "fragile"],
		["pastry", "Выпечка", "Магазин", 6.0, 520, "perishable"],
		["motor", "Электродвигатель", "Мастерская", 28.0, 1150, ""],
		["books", "Книги", "Библиотека", 12.0, 540, "paper"],
		["plants", "Саженцы", "Ферма", 9.0, 720, "fragile"],
		["parts", "Запчасти", "Лесничество", 16.0, 850, ""],
	],
	[
		["medical", "Медицинские принадлежности", "Фельдшерский пункт", 5.0, 650, ""],
		["tools", "Строительные инструменты", "Деревня за рекой", 18.0, 870, ""],
		["mail", "Корреспонденция", "Северная окраина", 2.0, 280, "paper"],
		["generator", "Запчасти генератора", "Лесничество", 13.0, 950, ""],
		["appliance", "Бытовая техника", "Частный дом", 9.0, 620, "fragile"],
		["clothes", "Тёплая одежда", "Удалённая деревня", 7.0, 580, ""],
	],
]

static func for_day(day: int) -> Array[Dictionary]:
	var rows: Array
	if day <= DAYS.size():
		rows = DAYS[day - 1]
	else:
		# Rotate known cargo/destination pairs without replaying story triggers.
		# A stable start and stride keep reloads independent of the scene RNG.
		var pool: Array = []
		for group: Array in DAYS:
			pool.append_array(group)
		rows = []
		var destinations := {}
		for offset in pool.size():
			var row: Array = pool[(day - 6 + offset * 5) % pool.size()]
			if destinations.has(row[2]):
				continue
			destinations[row[2]] = true
			rows.append(row)
			if rows.size() == 6:
				break
	var manifest: Array[Dictionary] = []
	for row: Array in rows:
		var order := {
			"id": "day%d_%s_%d" % [day, row[0], manifest.size() + 1],
			"title": row[1], "address": row[2], "kg": row[3], "pay": row[4],
			"personal": row[5] == "personal", "fragile": row[5] == "fragile",
			"perishable": row[5] == "perishable", "paper": row[5] in ["paper", "personal"],
			"food": row[5] in ["food", "perishable"]
		}
		order.make_read_only()
		manifest.append(order)
	manifest.make_read_only()
	return manifest
