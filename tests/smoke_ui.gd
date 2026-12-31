extends SceneTree
## Headless full-flow UI smoke test for Compile Errors: The Star Chart (Book 15).
## Run: godot --headless --path . --quit-after 300000 --script tests/smoke_ui.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 80:
			print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _reset(sound: bool = false, coach_seen: bool = true) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound}, "current": 0, "coach_seen": coach_seen}
	main._normalize_progress()


func _buttons_ok(label: String) -> void:
	_ck(main.buttons.size() > 0, label + " has registered buttons")
	var w: float = main.size.x
	var h: float = main.size.y
	var ids: Array = main.buttons.keys()
	for id in ids:
		var r: Rect2 = main.buttons[id]
		_ck(r.size.y >= 44.0, "%s button %s height %.1f >= 44" % [label, str(id), r.size.y])
		_ck(r.size.x >= 44.0, "%s button %s width %.1f >= 44" % [label, str(id), r.size.x])
		_ck(r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= w + 0.5 and r.end.y <= h + 0.5,
			"%s button %s inside viewport %s: %s" % [label, str(id), str(main.size), str(r)])
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: Rect2 = main.buttons[ids[i]]
			var b: Rect2 = main.buttons[ids[j]]
			_ck(not a.grow(-0.5).intersects(b.grow(-0.5)),
				"%s buttons %s and %s do not overlap" % [label, str(ids[i]), str(ids[j])])
	for hit in main.cell_hits:
		var cr: Rect2 = hit["rect"]
		_ck(cr.size.x >= 44.0 and cr.size.y >= 44.0, "%s cell %d >= 44 (%.1f)" % [label, int(hit["idx"]), cr.size.x])
		_ck(cr.position.x >= 0.0 and cr.end.x <= w and cr.position.y >= 0.0 and cr.end.y <= h, "%s cell %d inside viewport %s" % [label, int(hit["idx"]), str(main.size)])
	for i in range(main.cell_hits.size()):
		for j in range(i + 1, main.cell_hits.size()):
			var ca: Rect2 = main.cell_hits[i]["rect"]
			var cb: Rect2 = main.cell_hits[j]["rect"]
			_ck(not ca.grow(-0.5).intersects(cb.grow(-0.5)), "%s cells %d and %d do not overlap" % [label, int(main.cell_hits[i]["idx"]), int(main.cell_hits[j]["idx"])])


func _tap_button(id: String) -> void:
	_ck(main.buttons.has(id), "button exists: " + id)
	if main.buttons.has(id):
		main._pointer_down((main.buttons[id] as Rect2).get_center())


func _tap_cell(idx: int) -> void:
	for hit in main.cell_hits:
		if int(hit["idx"]) == idx:
			var r: Rect2 = hit["rect"]
			main._pointer_down(r.get_center())
			return
	_ck(false, "cell hit exists: %d" % idx)


func _solve_pointer() -> void:
	var n: int = E.grid_size(main.level)
	for i in range(n * n):
		if int(main.cells[i]) == E.EMPTY:
			# Tap only the stars that are still missing; pinned stars stay fixed.
			for si in E.solution_indices(main.level):
				if int(si) == i:
					_tap_cell(i)
					await _frames(1)
					break


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2027-01-01"

	_ck(main.font_display != null and main.font_bold != null and main.font_body != null and main.font_mono != null, "fonts loaded")
	_ck(main.font_display.resource_path.ends_with("Lato-Black.ttf") and main.font_bold.resource_path.ends_with("Lato-Bold.ttf") and main.font_body.resource_path.ends_with("Lato-Regular.ttf") and main.font_mono.resource_path.ends_with("ShareTechMono-Regular.ttf"), "bundled OFL fonts active")
	_ck(main.levels.size() == 90 and main.daily.size() == 366 and main.daily_by_key.size() == 366, "data loaded")
	_ck(main.notes.size() == 8 and main.chapters.size() == 6, "notes and chapters loaded")
	_ck(main.COACH_RULE.length() <= 120, "coach rule <= 120 characters")
	_ck(main.levels[0].has("par") and int(main.levels[0]["par"]) == 5 - E.given_indices(main.levels[0]).size(), "par equals missing stars")
	print("viewport size: ", main.size)

	# First-run coach.
	_reset(false, false)
	main._go_coach()
	await _frames(2)
	_ck(main.screen == "coach", "coach screen shown")
	_buttons_ok("coach")
	_tap_button("coach_start")
	await _frames(3)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "coach opens first chart")
	_ck(bool(main.progress["coach_seen"]), "coach seen flag saved")
	_ck(not main.solved and main.taps_used == 0, "chart 1 starts fresh")
	_buttons_ok("game chart 1")
	var n0: int = E.grid_size(main.level)
	_ck(main.cell_hits.size() == n0 * n0, "chart 1 exposes every cell hit zone")

	# Pinned star tap costs nothing and never changes state.
	var given_idx: int = int(E.given_indices(main.level)[0])
	var given_state: int = int(main.cells[given_idx])
	_tap_cell(given_idx)
	await _frames(2)
	_ck(main.taps_used == 0 and int(main.cells[given_idx]) == given_state, "pinned star tap costs no tap and stays fixed")
	_ck(main.message.begins_with("CHARTED STARS ARE FIXED"), "pinned tap explains fixed stars")

	# Three-state cycle, undo restores previous state and refunds tap.
	var open_wrong := -1
	for i in range(n0 * n0):
		if not E.is_given(main.level, i):
			var ok := true
			for si in E.solution_indices(main.level):
				if int(si) == i:
					ok = false
			if ok:
				open_wrong = i
				break
	_ck(open_wrong >= 0, "found a non-solution open cell")
	_tap_cell(open_wrong)
	await _frames(1)
	_ck(main.taps_used == 1 and int(main.cells[open_wrong]) == E.STAR, "first tap sets star")
	_tap_cell(open_wrong)
	await _frames(1)
	_ck(main.taps_used == 2 and int(main.cells[open_wrong]) == E.CROSS, "second tap sets cross")
	_tap_cell(open_wrong)
	await _frames(1)
	_ck(main.taps_used == 3 and int(main.cells[open_wrong]) == E.EMPTY, "third tap clears cell")
	_tap_cell(open_wrong)
	await _frames(1)
	_ck(main.taps_used == 4 and int(main.cells[open_wrong]) == E.STAR, "fourth tap sets star again")
	_tap_button("undo")
	await _frames(1)
	_ck(main.taps_used == 3 and int(main.cells[open_wrong]) == E.EMPTY, "undo restores previous cleared state")
	_tap_button("undo")
	await _frames(1)
	_ck(main.taps_used == 2 and int(main.cells[open_wrong]) == E.CROSS, "undo restores previous cross state")
	_tap_button("undo")
	await _frames(1)
	_ck(main.taps_used == 1 and int(main.cells[open_wrong]) == E.STAR, "undo restores previous star state")
	_tap_button("undo")
	await _frames(1)
	_ck(main.taps_used == 0 and int(main.cells[open_wrong]) == E.EMPTY, "undo all clears cell and taps")

	# Hint names a cell but does not place a star or charge a tap.
	_tap_button("hint")
	await _frames(2)
	_ck(main.hint_idx >= 0 and main.message.begins_with("ROW "), "hint names a cell")
	_ck(main.taps_used == 0 and int(main.cells[main.hint_idx]) == E.EMPTY, "hint does not place star or charge tap")
	_tap_button("restart")
	await _frames(2)
	_ck(main.taps_used == 0 and main.cells == E.start_cells(main.level), "restart restores opening")

	# Solve chart 1 by real pointer taps at par.
	await _solve_pointer()
	await _frames(3)
	_ck(main.solved, "chart 1 solved by pointer taps")
	_ck(main.taps_used == int(main.level["par"]), "chart 1 clean at par")
	_ck(main.run_rating == E.RATING_CLEAN, "chart 1 clean rating")
	_ck(bool(main.progress["solved"].get("1", false)), "chart 1 progress saved")
	_buttons_ok("chart 1 solved")
	var note0 := str(main.levels[0].get("note", ""))
	_ck(note0 == "n01" and bool(main.progress["seen"].get("n01", false)), "chart 1 opens ledger note 1")

	# Failure lock, undo rescue, restart.
	main._start_level(1, true)
	await _frames(2)
	var n1: int = E.grid_size(main.level)
	var wrong1 := -1
	for i in range(n1 * n1):
		if not E.is_given(main.level, i) and int(main.cells[i]) == E.EMPTY:
			var in_sol := false
			for si in E.solution_indices(main.level):
				if int(si) == i:
					in_sol = true
			if not in_sol:
				wrong1 = i
				break
	_ck(wrong1 >= 0, "found a wrong cell on chart 2")
	for k in range(int(main.level["budget"])):
		_tap_cell(wrong1)
		await _frames(1)
	_ck(main.failed and not main.solved, "budget exhaustion locks the chart")
	_ck(main.message.begins_with("TAPS SPENT"), "failure message shown")
	_buttons_ok("chart 2 failed")
	_tap_button("undo")
	await _frames(2)
	_ck(not main.failed and main.taps_used == int(main.level["budget"]) - 1, "undo rescues from failure and refunds")
	_tap_button("restart")
	await _frames(2)
	_ck(main.taps_used == 0 and not main.failed and main.cells == E.start_cells(main.level), "restart clears failure")

	# Title, ledger, manual, notes, detail, settings.
	main._go_title()
	await _frames(2)
	_buttons_ok("title")
	_tap_button("ledger")
	await _frames(2)
	_ck(main.screen == "ledger", "ledger opens")
	_buttons_ok("ledger")
	_tap_button("ch:1")
	await _frames(2)
	_ck(main.chapter_view == 1, "chapter tab switches")
	_buttons_ok("ledger chapter 2")
	_tap_button("ledger_prev")
	await _frames(2)
	_ck(main.chapter_view == 0, "ledger prev works")
	_tap_button("ledger_back")
	await _frames(2)
	_ck(main.screen == "title", "ledger back returns title")
	_tap_button("manual")
	await _frames(2)
	_ck(main.screen == "manual", "manual opens")
	_buttons_ok("manual")
	_tap_button("manual_back")
	await _frames(2)
	_tap_button("notes")
	await _frames(2)
	_ck(main.screen == "notes", "notes open")
	_buttons_ok("notes page 1")
	_tap_button("note:1")
	await _frames(2)
	_ck(main.screen == "notes" and main.message.contains("SEALED"), "sealed note refuses open")
	_tap_button("note:0")
	await _frames(2)
	_ck(main.screen == "detail", "open note opens detail")
	_buttons_ok("note detail")
	_tap_button("detail_back")
	await _frames(2)
	_tap_button("notes_next")
	await _frames(2)
	_ck(main.notes_page == 1, "notes next page")
	_buttons_ok("notes page 2")
	_tap_button("notes_back")
	await _frames(2)
	_ck(main.screen == "title", "notes back returns title")
	_tap_button("settings")
	await _frames(2)
	_ck(main.screen == "settings", "settings open")
	_buttons_ok("settings")
	var old_sound: bool = main._sound_on()
	_tap_button("sound")
	await _frames(2)
	_ck(main._sound_on() != old_sound, "sound toggle flips")
	_tap_button("back_settings")
	await _frames(2)
	_ck(main.screen == "title", "settings back returns title")

	# Daily chart solve, range fallback and end date.
	_tap_button("daily")
	await _frames(2)
	_ck(main.screen == "game" and main.is_daily, "daily opens")
	_buttons_ok("daily chart")
	_ck(main.daily_date == "2027-01-01", "daily uses today's date")
	await _solve_pointer()
	await _frames(3)
	_ck(main.solved, "daily solved by pointer")
	_ck(str(main.progress["daily"].get("2027-01-01", "")) != "", "daily seal saved")
	_buttons_ok("daily solved")
	_tap_button("next")
	await _frames(2)
	_ck(main.screen == "title", "daily done returns title")
	main.today_override = "2030-01-01"
	main._start_daily(true)
	await _frames(2)
	_ck(main.daily_date == "2027-01-01", "out-of-range date falls back to first daily")
	main.today_override = "2028-01-01"
	main._start_daily(true)
	await _frames(2)
	_ck(main.daily_date == "2028-01-01", "end date daily is reachable")
	main.today_override = "2027-01-01"
	main._go_title()
	await _frames(2)

	# Responsive geometry: standard, tall and wide viewports on 5x5, 6x6 and 7x7 charts.
	for sz in [Vector2i(360, 640), Vector2i(360, 780), Vector2i(480, 640)]:
		get_root().size = sz
		await _frames(3)
		main.today_override = "2027-01-01"
		for idx in [0, 15, 45, 89]:
			main._start_level(idx, true)
			await _frames(2)
			_buttons_ok("layout %s chart %d" % [str(sz), idx + 1])
			_ck(main.buttons.size() >= 4 and main.cell_hits.size() == E.grid_size(main.level) * E.grid_size(main.level),
				"layout %s chart %d exposes all controls" % [str(sz), idx + 1])
		for scr in ["title", "ledger", "notes", "settings", "manual"]:
			if scr == "title":
				main._go_title()
			elif scr == "ledger":
				main._go_ledger(0)
			elif scr == "notes":
				main._go_notes(0)
			elif scr == "settings":
				main._go_settings()
			else:
				main._go_manual("title")
			await _frames(2)
			_buttons_ok("layout %s screen %s" % [str(sz), scr])
		# Solved overlay geometry at this viewport.
		main._start_level(0, true)
		await _frames(2)
		await _solve_pointer()
		await _frames(3)
		_ck(main.solved, "layout %s chart 1 pointer solved" % str(sz))
		_buttons_ok("layout %s solved overlay" % str(sz))
		# Failed overlay geometry at this viewport.
		main._start_level(1, true)
		await _frames(2)
		main.failed = true
		main.cells = E.start_cells(main.level)
		await _frames(2)
		_buttons_ok("layout %s failed overlay" % str(sz))
	get_root().size = Vector2i(360, 640)
	await _frames(3)
	print("after resize: ", main.size)

	# Entire campaign: every chart opens, lays out and is pointer-solvable at par.
	for idx in range(90):
		main._start_level(idx, true)
		await _frames(1)
		if idx in [0, 15, 30, 45, 60, 75, 89]:
			_buttons_ok("campaign layout %d" % (idx + 1))
		await _solve_pointer()
		await _frames(1)
		_ck(main.solved, "campaign chart %d solved by pointer" % (idx + 1))
		_ck(main.run_rating == E.RATING_CLEAN, "campaign chart %d clean at par" % (idx + 1))
	_ck(main.progress["solved"].size() == 90, "all 90 campaign charts recorded")

	# Erase progress requires a second tap within three seconds.
	main._go_title()
	await _frames(2)
	_tap_button("settings")
	await _frames(2)
	_tap_button("erase")
	await _frames(1)
	_ck(int(main.progress["solved"].size()) == 90 and main.reset_armed_t > 0.0, "first erase tap only arms")
	_tap_button("erase")
	await _frames(2)
	_ck(int(main.progress["solved"].size()) == 0 and int(main.progress["ratings"].size()) == 0 and int(main.progress["daily"].size()) == 0 and int(main.progress["seen"].size()) == 0, "second erase tap clears progress")
	_ck(main.message == "PROGRESS ERASED.", "erase confirmation message")

	main.queue_free()
	await _frames(1)
	print("UI CHECKS: %d assertions, %d failures" % [checks, fails])
	if fails > 0:
		print("UI TEST FAIL")
		quit(1)
	else:
		print("UI TEST PASS")
		quit(0)
