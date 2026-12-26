extends SceneTree

# godot --headless --script res://test_unload.gd
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var field := RangeMap.new()
	var depot := Depot.new()
	var players: Array[Courier] = [Courier.new(), Courier.new()]
	root.add_child(field)
	root.add_child(depot)
	for courier in players:
		courier.add_child(courier.skin)
		root.add_child(courier)
		courier.position = Vector3(-1.5, 0, 3)
	depot.setup(players, field)
	depot.accept(0, 0)
	var box := depot.boxes[10]
	depot.grab(0)
	depot.grab(1)
	var ok := players[0].held == 10 and players[1].held == -1 and box.grips.size() == 1
	players[0].position = field.DEST[0] + Vector3.BACK
	box.position = field.DEST[0] + Vector3.UP
	# A delivery check must never release a held box or pay for it.
	depot.unload(box)
	print("held: money=", depot.money, " receipts=", depot.receipts.size(), " held_id=", players[0].held)
	ok = ok and depot.money == 0 and depot.receipts.is_empty() and players[0].held == 10 and box.grips.has(0)
	depot.release(0)
	depot.unload(box)
	print("released + retry: money=", depot.money, " receipts=", depot.receipts.size())
	ok = ok and depot.money == 300 and depot.receipts.size() == 1 and depot.jobs[0] == 1
	ok = ok and box.place == -2 and box.grips.is_empty() and players[0].held == -1
	print("TEST unload ", ok)
	quit(0 if ok else 1)
