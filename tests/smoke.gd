extends Node
## Avvia l'interfaccia vera, crea una partita, visita ogni schermata e popup.
##   godot --headless --path . tests/smoke.tscn

const S := preload("res://scripts/rules/sim.gd")

func _ready() -> void:
	Game.reset()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(3)
	Game.new_game("carovane", "Fumo", 100.0)
	main._clear_all()
	main._build_game()
	await _frames(3)
	var s: Dictionary = Game.state
	s.res = {"wood": 90000.0, "clay": 90000.0, "iron": 90000.0, "crop": 90000.0}
	for b in s.buildings:
		s.buildings[b] = 6
	s.items.append(S.make_item(s, "weapon", "epico"))
	s.items.append(S.make_item(s, "scroll", "raro"))
	Game.cmd("upgrade", ["field", 0])
	Game.cmd("train", ["spear", 20])
	Game.cmd("train", ["rider", 5])
	Game.skip(2)
	var o: Dictionary = s.oases[0]
	Game.cmd("send_march", [Vector2i(int(o.x), int(o.y)), {"spear": 10}, true, "attack"])
	var c: Dictionary = s.camps[0]
	Game.cmd("send_march", [Vector2i(int(c.x), int(c.y)), {"rider": 5}, false, "raid"])
	for id in ["fields", "village", "map", "army", "hero", "auction", "quests"]:
		main._show_screen(id)
		await _frames(2)
	main._open_popup("Campo", main._popup_field.bind(3)); await _frames(2)
	for b in ["barracks", "stable", "workshop", "hero", "auction", "embassy", "council"]:
		main._open_popup("Edificio", main._popup_building.bind(b)); await _frames(2)
	main._open_popup("Mappa", main._popup_tile.bind(Vector2i(int(o.x), int(o.y)))); await _frames(2)
	main._open_popup("Mappa", main._popup_tile.bind(Vector2i(int(c.x), int(c.y)))); await _frames(2)
	main._open_popup("Mappa", main._popup_tile.bind(Vector2i.ZERO)); await _frames(2)
	main._open_popup("Mappa", main._popup_tile.bind(Vector2i(10, -10))); await _frames(2)
	main._open_popup("Vendi", main._popup_sell.bind(int(s.items[0].id))); await _frames(2)
	main._open_popup("Rapporti", main._popup_reports); await _frames(2)
	main._open_popup("Impostazioni", main._popup_settings); await _frames(2)
	main._close_popup()
	Game.skip(30)
	Game.cmd("start_evasion", [48, true])
	for id in ["army", "hero", "quests", "map"]:
		main._show_screen(id)
		await _frames(2)
	print("SMOKE OK reports=%d items=%d marches=%d power=%d" % [s.reports.size(), s.items.size(), s.marches.size(), S.power(s)])
	for r in s.reports.slice(0, 6):
		print(" - ", r.title, " | ", r.text.replace("\n", " / "))
	Game.reset()
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
