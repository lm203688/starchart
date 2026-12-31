extends SceneTree
## Deterministic screenshot driver for Compile Errors: The Star Chart (Book 15).
## Run: XZ_SHOT_DIR=shots godot --path . --resolution 360x640 --script scripts/capture_shots.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""


func _initialize() -> void:
	out_dir = OS.get_environment("XZ_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("XZ_SHOT_TAG")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(file_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", file_name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _reset_progress(sound_on: bool = false, coach_seen: bool = true) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound_on}, "current": 0, "coach_seen": coach_seen}
	main._normalize_progress()


func _settle() -> void:
	main.tap_pulse_t = 0.0
	main.tap_pulse_idx = -1
	main.solved_pulse_t = 0.0
	await _frames(2)


func _partial_shot(level_idx: int, stars: int, crosses: int, file_name: String) -> void:
	main._start_level(level_idx, true)
	await _frames(3)
	var n: int = E.grid_size(main.level)
	var sol: Array = E.solution_indices(main.level)
	var par: int = int(main.level.get("par", 1))
	var want_stars: int = mini(stars, maxi(0, par - 1))
	var placed: int = 0
	for i in range(n * n):
		if sol.has(i) and not E.is_given(main.level, i) and placed < want_stars:
			main._toggle_cell(i)
			placed += 1
	var marked: int = 0
	for i in range(n * n):
		if marked >= crosses:
			break
		if not sol.has(i) and not E.is_given(main.level, i) and E.cell_state(main.cells, i) == E.EMPTY:
			main.cells[i] = E.CROSS
			marked += 1
	if placed + marked > 0:
		main.message = "ROW %d COL %d %s." % [1, 1, "MARKED CROSS" if marked > 0 else "STAR SET"]
		main.message_kind = "info"
	await _settle()
	await _shot(file_name)


func _solve_pointer() -> void:
	var sol: Array = E.solution_indices(main.level)
	for i in sol:
		if E.is_given(main.level, i):
			continue
		for hit in main.cell_hits:
			var h: Dictionary = hit
			if int(h["idx"]) == i:
				main._pointer_down((h["rect"] as Rect2).get_center())
				break


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2027-01-01"

	_reset_progress(false, true)
	for i in range(42):
		if i % 5 == 4:
			continue
		main.progress["solved"][str(i)] = true
		if i % 7 == 2:
			main.progress["ratings"][str(i)] = E.RATING_LATE
		elif i % 3 == 1:
			main.progress["ratings"][str(i)] = E.RATING_STEADY
		else:
			main.progress["ratings"][str(i)] = E.RATING_CLEAN
	for nid in ["n01", "n02", "n03", "n04", "n05"]:
		main.progress["seen"][nid] = true
	main.progress["daily"]["2027-01-01"] = E.RATING_CLEAN
	main._go_title()
	main.clock_t = 0.85
	await _frames(3)
	await _shot("01_title.png")

	_reset_progress(false, false)
	main._go_coach()
	main.clock_t = 0.85
	await _frames(3)
	await _shot("02_coach.png")

	_reset_progress(false, true)
	main._start_level(0, true)
	await _frames(3)
	await _shot("03_chart_01_fresh.png")

	_reset_progress(false, true)
	await _partial_shot(7, 2, 3, "04_chart_08_mid.png")

	_reset_progress(false, true)
	main._start_level(7, true)
	await _frames(3)
	_solve_pointer()
	await _settle()
	await _shot("05_chart_08_solved.png")

	_reset_progress(false, true)
	await _partial_shot(15, 3, 4, "06_chart_16_6x6.png")

	_reset_progress(false, true)
	await _partial_shot(60, 4, 6, "07_chart_61_7x7.png")

	_reset_progress(false, true)
	await _partial_shot(89, 6, 8, "08_chart_90_final.png")

	_reset_progress(false, true)
	for i in range(0, 76):
		if i % 4 == 3:
			continue
		main.progress["solved"][str(i)] = true
		if i % 7 == 2:
			main.progress["ratings"][str(i)] = E.RATING_LATE
		elif i % 3 == 1:
			main.progress["ratings"][str(i)] = E.RATING_STEADY
		else:
			main.progress["ratings"][str(i)] = E.RATING_CLEAN
	main._go_ledger(4)
	await _frames(3)
	await _shot("09_chart_index.png")

	_reset_progress(false, true)
	for nid in ["n01", "n02", "n03", "n04", "n05"]:
		main.progress["seen"][nid] = true
	main._go_notes(0)
	await _frames(3)
	await _shot("10_notes_p1.png")

	main._go_detail(4)
	await _frames(3)
	await _shot("11_note_detail.png")

	_reset_progress(false, true)
	main._go_manual("title")
	await _frames(3)
	await _shot("12_manual.png")

	_reset_progress(false, true)
	main._start_daily(true)
	await _frames(3)
	await _shot("13_daily.png")

	_reset_progress(false, true)
	main._go_settings()
	await _frames(3)
	await _shot("14_settings.png")

	print("CAPTURE DONE ", tag)
	main.queue_free()
	await _frames(1)
	quit(0)
