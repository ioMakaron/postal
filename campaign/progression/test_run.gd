extends SceneTree

const Run := preload("res://campaign/progression/run.gd")
var failures := 0


func check(success: bool, message: String) -> void:
	if not success:
		push_error(message)
		failures += 1


func _initialize() -> void:
	test_story()
	test_partial()
	test_bad_saves()
	print("Campaign progression failures: ", failures)
	quit(int(failures != 0))


func test_story() -> void:
	var run := Run.new()
	var seen := {}
	var total := 0
	for expected: int in [750, 2560, 2680, 4260, 3950]:
		check(run.orders.size() == (3 if run.day == 1 else 6), "Wrong shipment count")
		check(not run.next_day(), "Unconfirmed report skipped")
		for order in run.orders:
			var id: String = order.id
			check(not seen.has(id), "Reused shipment id")
			seen[id] = true
			check(run.status(id) == "available" and run.deliver(id) == 0, "Unaccepted shipment")
			check(run.accept(id) and not run.accept(id), "Duplicate acceptance")
			check(run.deliver(id) == order.pay and run.deliver(id) == 0, "Duplicate delivery")
			check(run.status(id) == "delivered" and not run.accept(id), "Reopened shipment")
		check(run.pending() == expected and run.balance == total, "Report total")
		check(run.settle() == expected and run.settle() == 0 and run.pending() == 0, "Duplicate report")
		total += expected
		check(run.balance == total, "Balance")
		check(run.next_day(), "Cannot advance after report")
	check(run.day == 6 and seen.size() == 27 and run.balance == 14200, "Free play transition")
	for i in 30:
		check(run.orders.size() == 6, "Free play count")
		var addresses := {}
		for order in run.orders:
			check(not seen.has(order.id) and not addresses.has(order.address), "Free play duplicate")
			seen[order.id] = true
			addresses[order.address] = true
		check(run.settle() == 0 and run.next_day(), "Empty shift")


func test_partial() -> void:
	var run := Run.new()
	var id: String = run.orders[0].id
	var lost: String = run.orders[1].id
	check(not run.accept("unknown") and run.deliver("unknown") == 0, "Unknown shipment")
	check(run.accept(id) and run.accept(lost), "Partial acceptance")
	for bad: float in [NAN, INF, -0.3, 100.0]:
		check(run.deliver(id, bad) == 0 and run.status(id) == "accepted", "Invalid condition")
	var saved := run.snapshot()
	check(run.deliver(id, 0.5) == 40 and not run.spend(40), "Half damage")
	var copy := Run.new()
	check(copy.restore(saved) and copy.status(id) == "accepted", "Snapshots should not alias")
	check(copy.restore(JSON.parse_string(JSON.stringify(run.snapshot()))), "JSON round trip")
	check(copy.deliver(id) == 0 and copy.settle() == 40, "Partial report after load")
	check(copy.deliver(lost) == 0 and not copy.accept(copy.orders[2].id), "Closed shift")
	check(run.restore(bytes_to_var(var_to_bytes(copy.snapshot()))), "Binary round trip")
	check(run.settle() == 0 and run.balance == 40, "Duplicate settlement after load")
	check(not run.spend(41) and not run.spend(-1) and run.spend(30), "Spending")
	check(run.next_day() and run.balance == 10 and not run.accept(lost), "Expired shipment")
	var ruined: String = run.orders[0].id
	check(run.accept(ruined) and run.deliver(ruined, 0.0) == 0, "Ruined shipment")
	check(run.status(ruined) == "delivered" and run.deliver(ruined) == 0, "Ruined replay")


func test_bad_saves() -> void:
	var run := Run.new()
	var id: String = run.orders[0].id
	run.accept(id)
	var before := run.snapshot()
	for edit: Dictionary in [
		{"version": 2}, {"day": 0}, {"day": 1.5}, {"balance": -20}, {"balance": "12"},
		{"closed": 1}, {"ledger": []}, {"ledger": {"ghost": 1.0}}, {"ledger": {id: NAN}},
		{"ledger": {id: -0.4}}, {"ledger": {id: 2.0}}, {"day": 2}
	]:
		check(not run.restore(before.merged(edit, true)), "Malformed save accepted")
		check(run.snapshot() == before, "Failed restore mutated state")
