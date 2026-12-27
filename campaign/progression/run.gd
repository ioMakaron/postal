extends RefCounted
## Solo shift ledger. The scene owns cargo, locations and recipient checks.
## A run snapshot belongs inside the same checkpoint as its physical parcels.
const Manifest := preload("res://campaign/progression/manifest.gd")
const VERSION := 1

var day := 1
var balance := 0
var closed := false
var orders: Array[Dictionary] = Manifest.for_day(1)
# Missing = not taken. A value of -1 marks a shipment awaiting delivery.
const IN_TRANSIT := -1.0
var _ledger := {}


func status(id: String) -> String:
	if _ledger.has(id):
		return "accepted" if _ledger[id] == IN_TRANSIT else "delivered"
	for order in orders:
		if order.id == id:
			return "available"
	return ""


func accept(id: String) -> bool:
	if closed or status(id) != "available":
		return false
	_ledger[id] = IN_TRANSIT
	return true


func condition(id: String) -> float:
	return _ledger.get(id, IN_TRANSIT)


## The caller confirms the handoff and converts Parcel.condition from 0..100.
## Return the amount earned, not yet spendable. A ruined parcel earns zero.
func deliver(id: String, quality: float = 1.0) -> int:
	if closed or status(id) != "accepted" or not is_finite(quality):
		return 0
	if quality < 0.0 or quality > 1.0:
		return 0
	_ledger[id] = quality
	return reward(id)


func reward(id: String) -> int:
	if condition(id) >= 0.0:
		for order in orders:
			if order.id == id:
				return roundi(order.pay * condition(id))
	return 0


func pending() -> int:
	if closed:
		return 0
	var amount := 0
	for order in orders:
		amount += reward(order.id)
	return amount


## Confirm the evening report once, even if some cargo never arrived.
func settle() -> int:
	var amount := pending()
	balance += amount
	closed = true
	return amount


func spend(cost: int) -> bool:
	if cost < 0 or cost > balance:
		return false
	balance -= cost
	return true


func next_day() -> bool:
	if not closed:
		return false
	day += 1
	orders = Manifest.for_day(day)
	_ledger.clear()
	closed = false
	return true


func snapshot() -> Dictionary:
	return {
		"version": VERSION, "day": day, "closed": closed,
		"balance": balance, "ledger": _ledger.duplicate()
	}


# Godot JSON loads integers as floats. Check before conversion.
static func _whole(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value) \
		and value >= 0 and value <= 9007199254740991 and int(value) == value


## Reject malformed data before mutating the live shift. Rebuild prices and
## handling flags from local definitions, never from a persisted UI object.
func restore(data: Dictionary) -> bool:
	if not _whole(data.get("version")) or data.version != VERSION:
		return false
	if not _whole(data.get("day")) or data.day < 1 or not _whole(data.get("balance")):
		return false
	if not data.get("closed") is bool or not data.get("ledger") is Dictionary:
		return false
	var next_orders := Manifest.for_day(int(data.day))
	var ledger: Dictionary = data.ledger
	if ledger.size() > next_orders.size():
		return false
	var verified := {}
	for order in next_orders:
		if ledger.has(order.id):
			var value: Variant = ledger[order.id]
			if not (value is int or value is float) or not is_finite(value):
				return false
			if value != IN_TRANSIT and (value < 0 or value > 1):
				return false
			verified[order.id] = float(value)
	if verified.size() != ledger.size():
		return false
	day = int(data.day)
	balance = int(data.balance)
	closed = data.closed
	orders = next_orders
	_ledger = verified
	return true
