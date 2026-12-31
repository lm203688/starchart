extends Control
## Compile Errors: The Star Chart (Book 15) - a calm star-placement puzzle.
## Screens: coach, title, manual, chart index, game (campaign or daily),
## ledger notes, note detail, settings. All artwork is drawn in code and all
## audio is synthesized at runtime.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://star_chart_save.json"
const COACH_RULE := "Tap a square to cycle empty, star, cross. One star per row, column and region. No two stars may touch."
const NOTE_FLOORS := [1, 12, 26, 40, 54, 68, 80, 90]

const BG := Color("0a1024")
const BG2 := Color("111b35")
const PANEL := Color("141f3a")
const PANEL_HI := Color("1d2b4d")
const LINE := Color("3c527c")
const INK := Color("172033")
const INK_SOFT := Color("44526b")
const PAPER := Color("efe6cf")
const PAPER_HI := Color("fbf4df")
const PAPER_LINE := Color("b9aa88")
const GOLD := Color("ffd166")
const GOLD_HI := Color("fff0bf")
const BRASS := Color("b88a4a")
const BRASS_DK := Color("6b4c2b")
const RED_INK := Color("9c2f3d")
const TEAL := Color("6ee7d8")
const SUCCESS := Color("8be0c8")
const WARNING := Color("ffb4a2")
const TEXT := Color("f5efe2")
const MUTED := Color("cdd6e3")
const DIM := Color("9fb0c8")
const CELL_EMPTY := Color("12213a")
const STAR_FILL := Color("3b3526")
const CROSS_COL := Color("8ea2c4")
const REGION_TINTS := [
	Color("2a4d6e"), Color("27545a"), Color("4a3c68"), Color("64522f"),
	Color("2d5a73"), Color("5b3a55"), Color("3c5a44"),
]

var data: Dictionary = {}
var notes: Array = []
var chapters: Array = []
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var chapter_view := 0
var is_daily := false
var daily_date := ""
var cells: Array = []
var taps_used := 0
var history: Array = []
var solved := false
var failed := false
var run_rating := ""
var stored_rating := ""
var message := ""
var message_kind := "hint"
var hint_idx := -1
var notes_page := 0
var note_detail := -1
var manual_from := "title"
var progress: Dictionary = {}
var today_override := ""
var buttons: Dictionary = {}
var cell_hits: Array = []
var tap_pulse_t := 0.0
var tap_pulse_idx := -1
var solved_pulse_t := 0.0
var reset_armed_t := 0.0
var clock_t := 0.0

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	if not bool(progress.get("coach_seen", false)):
		_go_coach()
	else:
		_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f: FileAccess = FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		notes = data.get("notes", [])
		chapters = data.get("chapters", [])
		levels = data.get("floors", [])
		daily = data.get("daily", [])
		for d in daily:
			var dd: Dictionary = d
			daily_by_key[str(dd.get("date", ""))] = dd


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	var std: Dictionary = st
	if typeof(std.get("sound")) != TYPE_BOOL:
		std["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0
	if typeof(progress.get("coach_seen")) != TYPE_BOOL:
		progress["coach_seen"] = false


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "ChartTones"
	add_child(audio_player)
	streams["click"] = _make_wav([246.94, 311.13], 0.03, 0.16, "soft")
	streams["turn"] = _make_wav([293.66, 392.0], 0.06, 0.20, "reed")
	streams["success"] = _make_wav([329.63, 415.3, 493.88, 659.25, 880.0], 0.08, 0.22, "bell")
	streams["alarm"] = _make_wav([146.0, 104.0], 0.12, 0.22, "soft")


func _make_wav(freqs: Array, step: float, vol: float, timbre: String = "soft") -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t: float = float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f: float = float(freqs[idx])
		var local: float = fmod(t, step) / step
		var env: float = (1.0 - local) * 0.8 + 0.06
		var s: float = sin(TAU * f * t)
		if timbre == "bell":
			s = s * 0.70 + sin(TAU * f * 2.0 * t) * 0.20 + sin(TAU * f * 3.0 * t) * 0.08
		elif timbre == "reed":
			s = s * 0.80 + sin(TAU * f * 2.0 * t) * 0.16
		else:
			s = s * 0.86 + sin(TAU * f * 2.0 * t) * 0.09
		var v: int = int(clamp(s * vol * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _today_pretty() -> String:
	return _pretty_date(daily_date if is_daily and daily_date != "" else _today())


func _pretty_date(t: String) -> String:
	if t.length() < 10:
		return t
	var months: Array = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi: int = int(t.substr(5, 2)) - 1
	if mi < 0 or mi > 11:
		mi = 0
	return "%s %s %s" % [t.substr(8, 2), months[mi], t.substr(0, 4)]


func _process(delta: float) -> void:
	clock_t += delta
	tap_pulse_t = maxf(0.0, tap_pulse_t - delta)
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


func _go_coach() -> void:
	screen = "coach"
	queue_redraw()


func _go_title() -> void:
	screen = "title"
	message = ""
	queue_redraw()


func _go_manual(from_screen: String = "title") -> void:
	manual_from = from_screen
	screen = "manual"
	message = ""
	queue_redraw()


func _go_ledger(chapter: int = -1) -> void:
	if chapter >= 0:
		chapter_view = clampi(chapter, 0, chapters.size() - 1)
	else:
		var cur: int = clampi(int(level.get("chapter", level_index / 15)), 0, chapters.size() - 1)
		chapter_view = cur
	screen = "ledger"
	message = ""
	queue_redraw()


func _go_notes(page: int = 0) -> void:
	notes_page = clampi(page, 0, 1)
	screen = "notes"
	message = ""
	queue_redraw()


func _go_detail(idx: int) -> void:
	note_detail = idx
	screen = "detail"
	message = ""
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	message = ""
	queue_redraw()


func _open_first() -> void:
	progress["coach_seen"] = true
	_write_save()
	var idx: int = E.first_unsolved(levels, progress["solved"])
	_start_level(idx, true)


func _set_fresh() -> void:
	cells = E.start_cells(level)
	taps_used = 0
	history = []
	solved = false
	failed = false
	run_rating = ""
	message = ""
	message_kind = "hint"
	hint_idx = -1
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	solved_pulse_t = 0.0


func _load_solved_view() -> void:
	cells = E.solution_cells(level)
	history = []
	hint_idx = -1
	var par: int = int(level.get("par", 1))
	if stored_rating == E.RATING_CLEAN:
		taps_used = par
	elif stored_rating == E.RATING_STEADY:
		taps_used = par + 2
	elif stored_rating == E.RATING_LATE:
		taps_used = par + 5
	else:
		taps_used = par
	solved = true
	failed = false
	run_rating = stored_rating
	message = ""
	tap_pulse_t = 0.0
	tap_pulse_idx = -1


func _start_level(idx: int, fresh: bool = false) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	is_daily = false
	daily_date = ""
	chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	_set_fresh()
	stored_rating = ""
	if not fresh:
		var key: String = str(int(level.get("id", level_index + 1)))
		if bool(progress["solved"].get(key, false)):
			stored_rating = str(progress["ratings"].get(key, ""))
			_load_solved_view()
	if not solved:
		message = "ONE STAR IN EVERY ROW, COLUMN AND REGION."
		message_kind = "hint"
	progress["current"] = level_index
	screen = "game"
	_play("click")
	queue_redraw()


func _start_daily(fresh: bool = false) -> void:
	var wanted: String = _today()
	if daily_by_key.has(wanted):
		daily_date = wanted
	elif daily.size() > 0:
		var d0: Dictionary = daily[0]
		daily_date = str(d0.get("date", "2027-01-01"))
	else:
		return
	var src: Dictionary = daily_by_key[daily_date]
	level = src.duplicate(true)
	level["name"] = "Daily Chart"
	level["chapter"] = 0
	is_daily = true
	level_index = -1
	stored_rating = ""
	_set_fresh()
	if not fresh and str(progress["daily"].get(daily_date, "")) != "":
		stored_rating = str(progress["daily"].get(daily_date, ""))
		_load_solved_view()
	if not solved:
		message = "TODAY'S CHART. ONE STAR IN EVERY LINE."
		message_kind = "hint"
	screen = "game"
	_play("click")
	queue_redraw()


func _toggle_cell(idx: int) -> void:
	if level.is_empty() or solved or failed:
		return
	var n: int = E.grid_size(level)
	if idx < 0 or idx >= n * n:
		return
	if E.is_given(level, idx):
		message = "CHARTED STARS ARE FIXED. READ THE LINES."
		message_kind = "warn"
		_play("alarm")
		queue_redraw()
		return
	var prev_state: int = E.cell_state(cells, idx)
	cells = E.cycle_cell(level, cells, idx)
	history.append({"idx": idx, "prev": prev_state})
	taps_used += 1
	hint_idx = -1
	tap_pulse_t = 0.36
	tap_pulse_idx = idx
	var budget: int = int(level.get("budget", int(level.get("par", 1)) + 10))
	_play("turn")
	if E.is_solved(level, cells):
		_on_solved()
		return
	var r: int = int(idx / n)
	var c: int = idx % n
	var state_word := "STAR SET"
	if int(cells[idx]) == E.CROSS:
		state_word = "MARKED CROSS"
	elif int(cells[idx]) == E.EMPTY:
		state_word = "CLEARED"
	if taps_used >= budget:
		failed = true
		message = "TAPS SPENT. UNDO A TAP OR RESTART."
		message_kind = "warn"
		_play("alarm")
	else:
		var conflicts: Array = E.conflict_indices(level, cells)
		if conflicts.size() > 0:
			var ci: int = int(conflicts[0])
			message = "CONFLICT AT ROW %d COL %d." % [int(ci / n) + 1, ci % n + 1]
			message_kind = "warn"
		else:
			message = "ROW %d COL %d %s." % [r + 1, c + 1, state_word]
			message_kind = "info"
	queue_redraw()


func _on_solved() -> void:
	solved = true
	failed = false
	hint_idx = -1
	var par: int = int(level.get("par", 1))
	var budget: int = int(level.get("budget", par + 10))
	var r: String = E.rating_for(taps_used, par, budget)
	run_rating = r
	if is_daily:
		var old_d: String = str(progress["daily"].get(daily_date, ""))
		if E.rating_rank(r) >= E.rating_rank(old_d):
			progress["daily"][daily_date] = r
			stored_rating = r
		else:
			stored_rating = old_d
	else:
		var key: String = str(int(level.get("id", level_index + 1)))
		progress["solved"][key] = true
		var old: String = str(progress["ratings"].get(key, ""))
		if E.rating_rank(r) >= E.rating_rank(old):
			progress["ratings"][key] = r
			stored_rating = r
		else:
			stored_rating = old
		var lid: String = str(level.get("note", ""))
		if lid != "":
			progress["seen"][lid] = true
	_write_save()
	message = "CHART RESTORED."
	message_kind = "success"
	solved_pulse_t = 0.9
	_play("success")
	queue_redraw()


func _undo() -> void:
	if level.is_empty() or solved:
		return
	if history.is_empty():
		message = "NOTHING TO UNDO."
		message_kind = "hint"
		_play("alarm")
		queue_redraw()
		return
	var rec: Dictionary = history.pop_back()
	var idx: int = int(rec.get("idx", -1))
	if idx >= 0 and idx < cells.size():
		cells[idx] = int(rec.get("prev", E.EMPTY))
	taps_used = maxi(0, taps_used - 1)
	failed = false
	run_rating = ""
	hint_idx = -1
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	message = "LAST TAP UNDONE.  TAPS %d." % taps_used
	message_kind = "hint"
	_play("click")
	queue_redraw()


func _restart() -> void:
	if level.is_empty() or solved:
		return
	_set_fresh()
	message = "CHART OPENING RESTORED.  TAPS 0."
	message_kind = "hint"
	_play("click")
	queue_redraw()


func _hint() -> void:
	if level.is_empty() or solved or failed:
		return
	var idx: int = E.find_hint_index(level, cells)
	if idx < 0:
		message = "EVERY STAR IS SETTLED."
		message_kind = "hint"
	else:
		hint_idx = idx
		var n: int = E.grid_size(level)
		message = "ROW %d COL %d: PLACE A STAR HERE." % [int(idx / n) + 1, idx % n + 1]
		message_kind = "hint"
	_play("click")
	queue_redraw()


func _on_button(id: String) -> void:
	if id == "coach_start" or id == "begin" or id == "manual_start":
		_open_first()
	elif id == "daily":
		_start_daily()
	elif id == "ledger" or id == "to_ledger" or id == "pages":
		_go_ledger()
	elif id == "notes":
		_go_notes(0)
	elif id == "manual":
		_go_manual("title")
	elif id == "manual_game":
		_go_manual("game")
	elif id == "manual_back":
		if manual_from == "game" and not level.is_empty():
			screen = "game"
		else:
			_go_title()
	elif id == "settings":
		_go_settings()
	elif id == "ch_prev" or id == "ledger_prev":
		chapter_view = clampi(chapter_view - 1, 0, chapters.size() - 1)
		_play("click")
	elif id == "ch_next" or id == "ledger_next":
		chapter_view = clampi(chapter_view + 1, 0, chapters.size() - 1)
		_play("click")
	elif id.begins_with("ch:"):
		chapter_view = clampi(int(id.substr(3)), 0, chapters.size() - 1)
		_play("click")
	elif id.begins_with("lvl:"):
		_start_level(int(id.substr(4)))
	elif id.begins_with("cell:"):
		_toggle_cell(int(id.substr(5)))
	elif id == "undo":
		_undo()
	elif id == "restart":
		_restart()
	elif id == "hint":
		_hint()
	elif id == "replay":
		if is_daily:
			_start_daily(true)
		else:
			_start_level(level_index, true)
	elif id == "next":
		if is_daily:
			_go_title()
		elif level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_ledger()
	elif id == "notes_prev":
		notes_page = clampi(notes_page - 1, 0, 1)
		_play("click")
	elif id == "notes_next":
		notes_page = clampi(notes_page + 1, 0, 1)
		_play("click")
	elif id == "notes_back":
		_go_title()
	elif id.begins_with("note:"):
		var ni: int = int(id.substr(5))
		if ni >= 0 and ni < notes.size():
			var nd: Dictionary = notes[ni]
			var lid: String = str(nd.get("id", ""))
			if bool(progress["seen"].get(lid, false)):
				_go_detail(ni)
			else:
				var fl: int = int(NOTE_FLOORS[clampi(ni, 0, NOTE_FLOORS.size() - 1)])
				message = "SEALED. RESTORE CHART %02d TO OPEN." % fl
				message_kind = "warn"
				_play("alarm")
	elif id == "detail_back" or id == "detail_pages":
		_go_notes(notes_page)
	elif id == "back_title" or id == "back_settings" or id == "ledger_back":
		_go_title()
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		_play("click")
	elif id == "erase":
		if reset_armed_t > 0.0:
			var keep_sound: bool = _sound_on()
			progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {}, "settings": {"sound": keep_sound}, "current": 0, "coach_seen": true}
			_write_save()
			reset_armed_t = 0.0
			message = "PROGRESS ERASED."
			_play("click")
		else:
			reset_armed_t = 3.0
			message = "TAP AGAIN WITHIN 3 SECONDS TO ERASE ALL PROGRESS."
			_play("alarm")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	for hitv in cell_hits:
		var h: Dictionary = hitv
		var hr: Rect2 = h.get("rect", Rect2())
		if hr.has_point(pos):
			_on_button("cell:%d" % int(h.get("idx", -1)))
			return


func _panel(rect: Rect2, fill: Color = PANEL, border: Color = LINE, border_w: float = 1.0) -> void:
	draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 3.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.30), true)
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 10) -> void:
	buttons[id] = rect
	var fill: Color = PANEL_HI
	var border: Color = LINE
	var fg: Color = TEXT
	if style == "primary":
		fill = GOLD
		border = GOLD_HI
		fg = INK
	elif style == "secondary":
		fill = PANEL_HI
		border = LINE
		fg = TEXT
	elif style == "ghost":
		fill = PANEL
		border = LINE
		fg = MUTED
	elif style == "danger":
		fill = BRASS_DK
		border = GOLD
		fg = GOLD_HI
	elif style == "tab":
		fill = PANEL
		border = LINE
		fg = MUTED
	draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 3.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.28), true)
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 1.2)
	draw_string(font_mono, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	var step: float = 28.0
	var x: float = 0.0
	while x <= w:
		draw_line(Vector2(x, 0), Vector2(x, h), Color(BG2, 0.75), 1.0)
		x += step
	var y: float = 0.0
	while y <= h:
		draw_line(Vector2(0, y), Vector2(w, y), Color(BG2, 0.75), 1.0)
		y += step
	draw_circle(Vector2(w * 0.5, h * 0.40), minf(w, h) * 0.52, Color(GOLD, 0.035))
	# A few quiet background stars.
	var pts := [[0.12, 0.16], [0.86, 0.12], [0.78, 0.30], [0.18, 0.58], [0.90, 0.68], [0.08, 0.84]]
	for p in pts:
		draw_circle(Vector2(w * float(p[0]), h * float(p[1])), 1.2, Color(GOLD_HI, 0.42))


func _wrap_lines(text: String, font: Font, fsize: int, max_w: float) -> Array:
	var out: Array = []
	var words: PackedStringArray = text.split(" ")
	var line := ""
	for word in words:
		var trial: String = word if line == "" else line + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w and line != "":
			out.append(line)
			line = word
		else:
			line = trial
	if line != "":
		out.append(line)
	return out


func _draw_wrapped(text: String, pos: Vector2, font: Font, fsize: int, color: Color, max_w: float, line_h: float) -> float:
	var lines: Array = _wrap_lines(text, font, fsize, max_w)
	var y: float = pos.y
	for line in lines:
		draw_string(font, Vector2(pos.x, y), str(line), HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, color)
		y += line_h
	return y - pos.y


func _draw_header(w: float, title: String, sub: String = "", fsize: int = 21) -> void:
	draw_string(font_display, Vector2(0, 38.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, GOLD_HI)
	if sub != "":
		draw_string(font_mono, Vector2(0, 56.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)


func _rating_short(r: String) -> String:
	if r == E.RATING_CLEAN:
		return "C"
	if r == E.RATING_STEADY:
		return "S"
	if r == E.RATING_LATE:
		return "L"
	return ""


func _draw_five_star(cx: float, cy: float, outer: float, color: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i in range(10):
		var rad: float = outer if i % 2 == 0 else outer * 0.44
		var ang: float = -PI * 0.5 + float(i) * PI / 5.0
		pts.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
	draw_colored_polygon(pts, color)


func _region_tint(g: int) -> Color:
	return REGION_TINTS[clampi(g, 0, REGION_TINTS.size() - 1)]


func _draw() -> void:
	buttons.clear()
	cell_hits.clear()
	var w: float = size.x
	var h: float = size.y
	if screen == "coach":
		_draw_coach(w, h)
	elif screen == "title":
		_draw_title(w, h)
	elif screen == "manual":
		_draw_manual(w, h)
	elif screen == "ledger":
		_draw_ledger(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "notes":
		_draw_notes(w, h)
	elif screen == "detail":
		_draw_detail(w, h)
	elif screen == "settings":
		_draw_settings(w, h)


# ------------------------------------------------------------------ coach
func _draw_mini_chart(x: float, y: float, s: float) -> void:
	draw_rect(Rect2(x + 2.0, y + 3.0, s, s), Color(0, 0, 0, 0.32), true)
	draw_rect(Rect2(x, y, s, s), PANEL, true)
	draw_rect(Rect2(x, y, s, s), LINE, false, 1.2)
	var n: int = 5
	var gap: float = 2.0
	var cell: float = (s - 16.0 - gap * float(n - 1)) / float(n)
	var base: float = 8.0
	var regions := [[0, 0, 1, 1, 1], [0, 2, 2, 1, 3], [0, 2, 4, 4, 3], [2, 2, 4, 3, 3], [4, 4, 4, 3, 3]]
	var stars := [[0, 1], [1, 4], [2, 0], [3, 2], [4, 3]]
	for r in range(n):
		for c in range(n):
			var g: int = int(regions[r][c])
			var rr := Rect2(x + base + float(c) * (cell + gap), y + base + float(r) * (cell + gap), cell, cell)
			var fill: Color = CELL_EMPTY.lerp(_region_tint(g), 0.40)
			var has_star := false
			for p in stars:
				if int(p[0]) == r and int(p[1]) == c:
					has_star = true
			if has_star:
				fill = STAR_FILL.lerp(_region_tint(g), 0.25)
			draw_rect(rr, fill, true)
			draw_rect(rr, Color(LINE, 0.45), false, 0.8)
	for r in range(n):
		for c in range(n):
			var cur: int = int(regions[r][c])
			var p0 := Vector2(x + base + float(c) * (cell + gap), y + base + float(r) * (cell + gap))
			if r == 0 or int(regions[r - 1][c]) != cur:
				draw_line(p0, Vector2(p0.x + cell, p0.y), Color(0.03, 0.05, 0.11, 0.95), 2.0)
			if r == n - 1 or int(regions[r + 1][c]) != cur:
				draw_line(Vector2(p0.x, p0.y + cell), Vector2(p0.x + cell, p0.y + cell), Color(0.03, 0.05, 0.11, 0.95), 2.0)
			if c == 0 or int(regions[r][c - 1]) != cur:
				draw_line(p0, Vector2(p0.x, p0.y + cell), Color(0.03, 0.05, 0.11, 0.95), 2.0)
			if c == n - 1 or int(regions[r][c + 1]) != cur:
				draw_line(Vector2(p0.x + cell, p0.y), Vector2(p0.x + cell, p0.y + cell), Color(0.03, 0.05, 0.11, 0.95), 2.0)
	for p in stars:
		var cx: float = x + base + float(int(p[1])) * (cell + gap) + cell * 0.5
		var cy: float = y + base + float(int(p[0])) * (cell + gap) + cell * 0.5
		draw_circle(Vector2(cx, cy), cell * 0.40, Color(GOLD, 0.13))
		_draw_five_star(cx, cy, cell * 0.31, GOLD)
		draw_circle(Vector2(cx, cy), cell * 0.09, GOLD_HI)


func _draw_coach(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.26)
	var cw: float = minf(332.0, w - 28.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 42.0 + oy
	var ch: float = 520.0
	_panel(Rect2(cx, cy, cw, ch), PANEL, GOLD, 1.6)
	draw_rect(Rect2(cx + 7.0, cy + 7.0, cw - 14.0, ch - 14.0), Color(LINE, 0.9), false, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 30.0), "FIRST VISIT  /  THE NIGHT LEDGER", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, GOLD)
	draw_string(font_display, Vector2(cx, cy + 68.0), "RESTORE THE STARS.", HORIZONTAL_ALIGNMENT_CENTER, cw, 24, TEXT)
	draw_string(font_display, Vector2(cx, cy + 98.0), "ONE CHART AT A TIME.", HORIZONTAL_ALIGNMENT_CENTER, cw, 21, GOLD_HI)
	var ms: float = minf(196.0, cw - 92.0)
	_draw_mini_chart(cx + (cw - ms) * 0.5, cy + 118.0, ms)
	draw_string(font_mono, Vector2(cx, cy + 336.0), "ONE STAR PER ROW, COLUMN AND REGION", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, MUTED)
	_draw_wrapped(COACH_RULE, Vector2(cx + 22.0, cy + 368.0), font_body, 12, TEXT, cw - 44.0, 18.0)
	draw_string(font_body, Vector2(cx, cy + 430.0), "Pinned stars are already correct. No two stars may touch, even at a corner.", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, MUTED)
	draw_string(font_mono, Vector2(cx, cy + 468.0), "UNDO ANY TAP.  NO TIMER.  NO GUESSING.", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, GOLD_HI)
	_button("coach_start", Rect2((w - 272.0) * 0.5, cy + ch + 12.0, 272.0, 50.0), "OPEN THE FIRST CHART", "primary", 11)


# ------------------------------------------------------------------ title
func _draw_title_emblem(cx: float, cy: float, s: float) -> void:
	draw_circle(Vector2(cx, cy), 62.0 * s, Color(GOLD, 0.06))
	draw_circle(Vector2(cx, cy), 52.0 * s, Color(GOLD, 0.07))
	_draw_mini_chart(cx - 56.0 * s, cy - 56.0 * s, 112.0 * s)


func _draw_title(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.30)
	var solved_n: int = E.count_solved(levels, progress["solved"])
	var seen_n: int = E.count_seen_notes(notes, progress["seen"])
	draw_string(font_mono, Vector2(0, 27.0), "COMPILE ERRORS  /  VOLUME II", HORIZONTAL_ALIGNMENT_CENTER, w, 8, GOLD)
	draw_string(font_display, Vector2(0, 96.0), "STAR", HORIZONTAL_ALIGNMENT_CENTER, w, 48, GOLD_HI)
	draw_string(font_display, Vector2(0, 142.0), "CHART", HORIZONTAL_ALIGNMENT_CENTER, w, 50, GOLD)
	draw_line(Vector2(w * 0.34, 155.0), Vector2(w * 0.66, 155.0), GOLD, 1.5)
	draw_circle(Vector2(w * 0.5, 155.0), 3.0, GOLD_HI)
	draw_string(font_mono, Vector2(0, 174.0), "A STAR-PLACEMENT LOGIC PUZZLE", HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	_draw_title_emblem(w * 0.5, 234.0 + oy, 0.86)
	var cw: float = minf(304.0, w - 40.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 300.0 + oy
	_panel(Rect2(cx, cy, cw, 48.0), PANEL, LINE, 1.0)
	draw_line(Vector2(cx + cw * 0.5, cy + 7.0), Vector2(cx + cw * 0.5, cy + 41.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 23.0), "CHARTS  %d / 90" % solved_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 10, GOLD_HI)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 23.0), "NOTES  %d / 8" % seen_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 10, GOLD_HI)
	draw_string(font_mono, Vector2(cx, cy + 38.0), "STAR CHARTS RESTORED", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 38.0), "LEDGER NOTES OPENED", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	var bx: float = (w - 276.0) * 0.5
	var by: float = 358.0 + oy
	var done_today: bool = str(progress["daily"].get(daily_date, "")) != ""
	if not done_today and daily_by_key.has(_today()):
		done_today = str(progress["daily"].get(_today(), "")) != ""
	_button("begin", Rect2(bx, by, 276.0, 50.0), "BEGIN THE NIGHT LEDGER", "primary", 11)
	_button("daily", Rect2(bx, by + 58.0, 276.0, 48.0), "DAILY CHART" + ("  /  RESTORED" if done_today else ""), "secondary", 10)
	var hw: float = 124.0
	var gap: float = 12.0
	var rx: float = (w - (hw * 2.0 + gap)) * 0.5
	_button("ledger", Rect2(rx, by + 114.0, hw, 46.0), "CHART INDEX", "secondary", 9)
	_button("notes", Rect2(rx + hw + gap, by + 114.0, hw, 46.0), "LEDGER NOTES", "secondary", 9)
	_button("manual", Rect2(rx, by + 168.0, hw, 46.0), "HOW TO PLAY", "secondary", 9)
	_button("settings", Rect2(rx + hw + gap, by + 168.0, hw, 46.0), "SETTINGS", "secondary", 9)
	draw_string(font_mono, Vector2(0, minf(h - 14.0, 598.0 + oy)), "OFFLINE  /  NO ADS  /  NO ACCOUNTS  /  NO IAP", HORIZONTAL_ALIGNMENT_CENTER, w, 7, DIM)


# ------------------------------------------------------------------ manual
func _draw_manual(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.25)
	_draw_header(w, "HOW TO READ A STAR CHART", "FIVE THINGS TO KNOW", 18)
	var cw: float = minf(328.0, w - 32.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 74.0 + oy
	var ch: float = 456.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.32), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER_LINE, false, 1.4)
	draw_line(Vector2(cx + 34.0, cy + 10.0), Vector2(cx + 34.0, cy + ch - 10.0), Color(RED_INK, 0.65), 1.0)
	var tx: float = cx + 46.0
	var tw: float = cw - 62.0
	var y: float = cy + 26.0
	var items: Array = [
		["1  READ THE LINES", "Every row, every column and every shaded region holds exactly one star. Pinned stars are already correct."],
		["2  PLACE A STAR", "Tap an empty square once for a star, again for a cross, again to clear. Pinned stars never move."],
		["3  KEEP THEM APART", "No two stars may touch horizontally, vertically or diagonally, not even at a corner."],
		["4  MARK AND UNDO", "Crosses are your own notes. UNDO restores the last square and refunds one tap. HINT names one missing star without placing it."],
		["5  RATINGS AND LIMITS", "One tap per missing star is STRAIGHT CHART (par). Within par + 6 is STEADY, within budget CLOUDED. At budget, taps lock until UNDO or RESTART."],
	]
	for it in items:
		var pair: Array = it
		draw_string(font_mono, Vector2(tx, y), str(pair[0]), HORIZONTAL_ALIGNMENT_LEFT, tw, 9, RED_INK)
		y += 16.0
		var used: float = _draw_wrapped(str(pair[1]), Vector2(tx, y), font_body, 10, INK, tw, 13.4)
		y += used + 10.0
	draw_string(font_mono, Vector2(tx, cy + ch - 15.0), "ONE UNIQUE STAR PLAN PER CHART.  NO TIMER.", HORIZONTAL_ALIGNMENT_LEFT, tw, 7, INK_SOFT)
	_button("manual_back", Rect2(18.0, cy + ch + 12.0, 116.0, 46.0), "BACK", "secondary", 10)
	_button("manual_start", Rect2(w - 190.0, cy + ch + 12.0, 172.0, 46.0), "BEGIN THE LEDGER", "primary", 9)


# ------------------------------------------------------------------ chart index
func _draw_ledger(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.28)
	var solved_n: int = E.count_solved(levels, progress["solved"])
	var chapter_names: Array = data.get("meta", {}).get("chapter_titles", [])
	var _names: Array = chapter_names
	_draw_header(w, "CHART INDEX", "%d OF 90 CHARTS RESTORED  /  SIX WATCHES" % solved_n, 21)
	var gap: float = 7.0
	var tw: float = minf(104.0, (w - 24.0 - gap * 2.0) / 3.0)
	var total_w: float = tw * 3.0 + gap * 2.0
	var tx0: float = (w - total_w) * 0.5
	var ty0: float = 72.0 + oy
	for i in range(6):
		var col: int = i % 3
		var row: int = int(i / 3)
		var selected: bool = i == chapter_view
		var chd: Dictionary = chapters[i]
		var label: String = str(chd.get("roman", str(i + 1)))
		var st: String = "primary" if selected else "tab"
		_button("ch:%d" % i, Rect2(tx0 + float(col) * (tw + gap), ty0 + float(row) * 52.0, tw, 46.0), label, st, 11)
	var chd2: Dictionary = chapters[chapter_view]
	var head_y: float = ty0 + 124.0
	draw_string(font_bold, Vector2(0, head_y), str(chd2.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 18, GOLD_HI)
	draw_string(font_mono, Vector2(0, head_y + 17.0), "%s  /  15 CHARTS" % str(chd2.get("tag", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	var grid_top: float = head_y + 30.0
	var gw: float = minf(100.0, (w - 24.0 - 12.0) / 3.0)
	var gh: float = 44.0
	var gx0: float = (w - (gw * 3.0 + 12.0)) * 0.5
	for slot in range(15):
		var idx: int = chapter_view * 15 + slot
		if idx >= levels.size():
			continue
		var lv: Dictionary = levels[idx]
		var key: String = str(int(lv.get("id", idx + 1)))
		var is_s: bool = bool(progress["solved"].get(key, false))
		var rating: String = str(progress["ratings"].get(key, ""))
		var style: String = "primary" if is_s else "secondary"
		var col2: int = slot % 3
		var row2: int = int(slot / 3)
		var x: float = gx0 + float(col2) * (gw + 6.0)
		var y: float = grid_top + float(row2) * (gh + 6.0)
		_button("lvl:%d" % idx, Rect2(x, y, gw, gh), "CHART %02d" % (slot + 1), style, 9)
		if is_s:
			var rs: String = _rating_short(rating)
			if rs != "":
				draw_circle(Vector2(x + gw - 12.0, y + 22.0), 7.0, INK)
				draw_string(font_mono, Vector2(x + gw - 19.0, y + 26.0), rs, HORIZONTAL_ALIGNMENT_CENTER, 14.0, 8, GOLD_HI)
	var by: float = maxf(grid_top + 5.0 * 50.0 + 10.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("ledger_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9)
	_button("ledger_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9)
	_button("ledger_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9)


# ------------------------------------------------------------------ notes
func _draw_notes(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.28)
	var seen_n: int = E.count_seen_notes(notes, progress["seen"])
	_draw_header(w, "LEDGER NOTES", "%d OF 8 NOTES FILED  /  PAGE %d OF 2" % [seen_n, notes_page + 1], 21)
	var margin: float = 16.0
	var gap: float = 12.0
	var cw: float = (w - margin * 2.0 - gap) * 0.5
	var ch: float = 142.0
	var top: float = 80.0 + oy
	for k in range(4):
		var idx: int = notes_page * 4 + k
		if idx >= notes.size():
			continue
		var nd: Dictionary = notes[idx]
		var lid: String = str(nd.get("id", ""))
		var opened: bool = bool(progress["seen"].get(lid, false))
		var col: int = k % 2
		var row: int = int(k / 2)
		var x: float = margin + float(col) * (cw + gap)
		var y: float = top + float(row) * (ch + gap)
		var style: String = "secondary" if opened else "ghost"
		_button("note:%d" % idx, Rect2(x, y, cw, ch), "", style, 10)
		draw_rect(Rect2(x, y, cw, ch), GOLD if opened else LINE, false, 1.0)
		var ecx: float = x + cw * 0.5
		var ecy: float = y + 42.0
		if opened:
			draw_circle(Vector2(ecx, ecy), 18.0, Color(GOLD, 0.12))
			_draw_five_star(ecx, ecy, 15.0, GOLD)
		else:
			draw_arc(Vector2(ecx, ecy + 3.0), 13.0, 0.0, TAU, 28, DIM, 1.4, true)
			draw_rect(Rect2(ecx - 9.0, ecy + 1.0, 18.0, 14.0), PANEL_HI, true)
			draw_rect(Rect2(ecx - 9.0, ecy + 1.0, 18.0, 14.0), DIM, false, 1.0)
			draw_arc(Vector2(ecx, ecy - 4.0), 6.0, PI, TAU, 16, DIM, 1.4, true)
		draw_string(font_mono, Vector2(x, y + 78.0), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, cw, 7, GOLD if opened else DIM)
		if opened:
			var lines: Array = _wrap_lines(str(nd.get("title", "")), font_bold, 11, cw - 18.0)
			for li in range(mini(2, lines.size())):
				draw_string(font_bold, Vector2(x, y + 98.0 + float(li) * 15.0), str(lines[li]), HORIZONTAL_ALIGNMENT_CENTER, cw, 11, TEXT)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, GOLD_HI)
		else:
			draw_string(font_bold, Vector2(x, y + 100.0), "SEALED", HORIZONTAL_ALIGNMENT_CENTER, cw, 12, MUTED)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "RESTORE CHART %02d" % int(NOTE_FLOORS[clampi(idx, 0, NOTE_FLOORS.size() - 1)]), HORIZONTAL_ALIGNMENT_CENTER, cw, 6, DIM)
	if message != "":
		draw_string(font_mono, Vector2(0, top + ch * 2.0 + gap + 24.0), message, HORIZONTAL_ALIGNMENT_CENTER, w, 7, GOLD_HI)
	var by: float = maxf(top + ch * 2.0 + gap + 44.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("notes_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9)
	_button("notes_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9)
	_button("notes_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9)


func _draw_detail(w: float, h: float) -> void:
	_draw_bg(w, h)
	var nd: Dictionary = notes[clampi(note_detail, 0, notes.size() - 1)]
	var oy: float = maxf(0.0, (h - 640.0) * 0.22)
	draw_string(font_mono, Vector2(0, 24.0 + oy), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, w, 8, GOLD)
	draw_string(font_display, Vector2(0, 50.0 + oy), str(nd.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 20, GOLD_HI)
	draw_line(Vector2(w * 0.36, 63.0 + oy), Vector2(w * 0.64, 63.0 + oy), GOLD, 1.2)
	var cw: float = minf(328.0, w - 32.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 78.0 + oy
	var ch: float = 446.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.34), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER_LINE, false, 1.4)
	draw_line(Vector2(cx + 30.0, cy + 10.0), Vector2(cx + 30.0, cy + ch - 10.0), Color(RED_INK, 0.62), 1.0)
	var tx: float = cx + 44.0
	var tw: float = cw - 62.0
	var ty: float = cy + 30.0
	var paras: PackedStringArray = str(nd.get("body", "")).split("\n\n")
	for para in paras:
		if ty > cy + ch - 24.0:
			break
		ty += _draw_wrapped(str(para), Vector2(tx, ty), font_body, 11, INK, tw, 17.0)
		ty += 10.0
	draw_string(font_mono, Vector2(tx, cy + ch - 14.0), "THE STAR CHART  /  LEDGER NOTES", HORIZONTAL_ALIGNMENT_LEFT, tw, 7, INK_SOFT)
	_button("detail_back", Rect2(18.0, cy + ch + 12.0, 126.0, 46.0), "ALL NOTES", "secondary", 9)
	_button("detail_pages", Rect2(w - 144.0, cy + ch + 12.0, 126.0, 46.0), "RETURN TO NOTES", "primary", 8)


# ------------------------------------------------------------------ settings
func _draw_settings(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.30)
	_draw_header(w, "SETTINGS", "THE OBSERVATORY KEEPS ITS OWN COUNSEL", 22)
	var cw: float = minf(316.0, w - 40.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 90.0 + oy
	_panel(Rect2(cx, cy, cw, 286.0), PANEL, LINE, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 27.0), "SOUNDSCAPE", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, GOLD)
	draw_string(font_body, Vector2(cx + 20.0, cy + 45.0), "Soft chart clicks and star chimes, synthesized on device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("sound", Rect2(cx + 20.0, cy + 58.0, cw - 40.0, 48.0), "SOUND: " + ("ON" if _sound_on() else "OFF"), "secondary", 11)
	draw_line(Vector2(cx + 18.0, cy + 122.0), Vector2(cx + cw - 18.0, cy + 122.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 146.0), "PROGRESS", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, GOLD)
	draw_string(font_body, Vector2(cx + 20.0, cy + 164.0), "Charts, ratings, daily seals and notes stay on this device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("erase", Rect2(cx + 20.0, cy + 178.0, cw - 40.0, 48.0), "ERASE PROGRESS", "danger", 10)
	if reset_armed_t > 0.0:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "TAP AGAIN WITHIN 3 SECONDS TO ERASE ALL PROGRESS.", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, GOLD_HI)
	else:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "OFFLINE  /  NO ACCOUNT  /  NO TRACKING", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	draw_string(font_mono, Vector2(cx, cy + 266.0), "NO ADS  /  NO IN-APP PURCHASES", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	_button("back_settings", Rect2((w - 170.0) * 0.5, cy + 310.0, 170.0, 46.0), "BACK TO TITLE", "primary", 9)


# ------------------------------------------------------------------ game
func _draw_board(w: float, h: float, card_top: float, card_bottom: float, interactive: bool, dim: bool = false) -> void:
	var card_x: float = 6.0
	var card_w: float = w - 12.0
	var card_right: float = card_x + card_w
	draw_rect(Rect2(card_x + 3.0, card_top + 5.0, card_w, card_bottom - card_top), Color(0, 0, 0, 0.36), true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), PANEL, true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), BRASS, false, 1.5)
	draw_rect(Rect2(card_x + 5.0, card_top + 5.0, card_w - 10.0, card_bottom - card_top - 10.0), Color(LINE, 0.65), false, 1.0)
	var n: int = E.grid_size(level)
	var total_stars: int = E.solution_indices(level).size()
	var placed: int = 0
	for idx in E.solution_indices(level):
		if idx < cells.size() and int(cells[int(idx)]) == E.STAR:
			placed += 1
	draw_string(font_mono, Vector2(card_x + 14.0, card_top + 22.0), "STARS %d/%d   TAPS %02d/%02d" % [placed, total_stars, taps_used, int(level.get("budget", 1))], HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.72, 8, GOLD_HI)
	draw_string(font_mono, Vector2(card_right - 104.0, card_top + 22.0), "PAR %02d" % int(level.get("par", 0)), HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 8, TEXT)
	draw_line(Vector2(card_x + 12.0, card_top + 30.0), Vector2(card_right - 12.0, card_top + 30.0), Color(LINE, 0.8), 1.0)

	var gap: float = 8.0 if n == 5 else (6.0 if n == 6 else 4.0)
	var inner_w: float = card_w - 12.0
	var area_top: float = card_top + 40.0
	var area_bottom: float = card_bottom - 32.0
	var avail_h: float = maxf(10.0, area_bottom - area_top)
	var cell_w: float = (inner_w - gap * float(n - 1)) / float(n)
	var cell_h_lim: float = (avail_h - gap * float(n - 1)) / float(n)
	var cell: float = minf(56.0, minf(cell_w, cell_h_lim))
	var grid_w: float = float(n) * cell + gap * float(n - 1)
	var start_x: float = card_x + (card_w - grid_w) * 0.5
	var start_y: float = area_top + maxf(0.0, (avail_h - grid_w) * 0.42)
	var conflicts: Array = E.conflict_indices(level, cells)

	# Cell fills and symbols.
	for r in range(n):
		for c in range(n):
			var idx: int = r * n + c
			var x: float = start_x + float(c) * (cell + gap)
			var y: float = start_y + float(r) * (cell + gap)
			var rect := Rect2(x, y, cell, cell)
			if interactive:
				cell_hits.append({"idx": idx, "rect": rect})
			var gid: int = E.region_at(level, idx)
			var tint: Color = _region_tint(gid)
			var state: int = E.cell_state(cells, idx)
			var fill: Color = CELL_EMPTY.lerp(tint, 0.38)
			if state == E.STAR:
				fill = STAR_FILL.lerp(tint, 0.25)
			elif state == E.CROSS:
				fill = CELL_EMPTY.lerp(tint, 0.22)
			if dim:
				fill = Color(fill, 0.72)
			draw_rect(rect, fill, true)
			draw_rect(rect, Color(LINE, 0.32), false, 0.7)

	# Region boundaries: thick dark lines so region identity is not color-only.
	var boundary_col := Color(0.025, 0.045, 0.10, 0.98)
	for r in range(n):
		for c in range(n):
			var idx2: int = r * n + c
			var cur: int = E.region_at(level, idx2)
			var x2: float = start_x + float(c) * (cell + gap)
			var y2: float = start_y + float(r) * (cell + gap)
			if r == 0 or E.region_at(level, (r - 1) * n + c) != cur:
				draw_line(Vector2(x2, y2), Vector2(x2 + cell, y2), boundary_col, 2.4)
			if r == n - 1 or E.region_at(level, (r + 1) * n + c) != cur:
				draw_line(Vector2(x2, y2 + cell), Vector2(x2 + cell, y2 + cell), boundary_col, 2.4)
			if c == 0 or E.region_at(level, r * n + c - 1) != cur:
				draw_line(Vector2(x2, y2), Vector2(x2, y2 + cell), boundary_col, 2.4)
			if c == n - 1 or E.region_at(level, r * n + c + 1) != cur:
				draw_line(Vector2(x2 + cell, y2), Vector2(x2 + cell, y2 + cell), boundary_col, 2.4)

	# Stars, crosses, pins, conflicts, pulses.
	for r in range(n):
		for c in range(n):
			var idx3: int = r * n + c
			var x3: float = start_x + float(c) * (cell + gap)
			var y3: float = start_y + float(r) * (cell + gap)
			var rect3 := Rect2(x3, y3, cell, cell)
			var state3: int = E.cell_state(cells, idx3)
			if state3 == E.STAR:
				var cx: float = x3 + cell * 0.5
				var cy: float = y3 + cell * 0.5
				draw_circle(Vector2(cx, cy), cell * 0.40, Color(GOLD, 0.13))
				draw_circle(Vector2(cx, cy), cell * 0.29, Color(GOLD, 0.22))
				_draw_five_star(cx, cy, cell * 0.31, GOLD)
				draw_circle(Vector2(cx, cy), cell * 0.085, GOLD_HI)
				if E.is_given(level, idx3):
					draw_rect(rect3.grow(-1.2), Color(TEAL, 0.80), false, 1.4)
			elif state3 == E.CROSS:
				var inset: float = cell * 0.28
				draw_line(Vector2(x3 + inset, y3 + inset), Vector2(x3 + cell - inset, y3 + cell - inset), CROSS_COL, 2.2)
				draw_line(Vector2(x3 + cell - inset, y3 + inset), Vector2(x3 + inset, y3 + cell - inset), CROSS_COL, 2.2)
			if conflicts.has(idx3):
				draw_rect(rect3.grow(-1.0), WARNING, false, 2.0)
			if idx3 == tap_pulse_idx and tap_pulse_t > 0.0:
				draw_rect(rect3.grow(1.0), GOLD_HI, false, 2.0)
			if idx3 == hint_idx and interactive:
				var pulse: float = 0.55 + 0.35 * sin(clock_t * 7.0)
				draw_rect(rect3.grow(1.5), Color(GOLD_HI, pulse), false, 2.5)

	var leg_y: float = card_bottom - 20.0
	draw_line(Vector2(card_x + 12.0, leg_y - 8.0), Vector2(card_right - 12.0, leg_y - 8.0), Color(LINE, 0.65), 1.0)
	draw_string(font_mono, Vector2(card_x + 14.0, leg_y + 4.0), "PINNED = FIXED  /  NO TOUCHING", HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.62, 6, MUTED)
	draw_string(font_mono, Vector2(card_right - 140.0, leg_y + 4.0), "TAP: STAR / CROSS / CLEAR", HORIZONTAL_ALIGNMENT_RIGHT, 126.0, 6, MUTED)


func _draw_game(w: float, h: float) -> void:
	_draw_bg(w, h)
	var ctrl_y: float = h - 56.0
	var msg_y: float = ctrl_y - 34.0
	var card_top: float = 66.0
	var card_bottom: float = msg_y - 6.0
	if is_daily:
		_button("back_title", Rect2(12.0, 10.0, 82.0, 46.0), "TITLE", "secondary", 8)
		draw_string(font_mono, Vector2(100.0, 24.0), "DAILY CHART  /  %s" % _today_pretty(), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, GOLD)
		draw_string(font_bold, Vector2(100.0, 46.0), "TODAY'S CHART", HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 18, GOLD_HI)
	else:
		_button("to_ledger", Rect2(12.0, 10.0, 82.0, 46.0), "INDEX", "secondary", 8)
		var chd: Dictionary = chapters[clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)]
		draw_string(font_mono, Vector2(100.0, 24.0), "%s  /  CHART %02d" % [str(chd.get("roman", "I")), level_index + 1], HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, GOLD)
		draw_string(font_bold, Vector2(100.0, 46.0), str(level.get("name", "Chart")), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 17, GOLD_HI)
	var interactive: bool = not solved and not failed
	_draw_board(w, h, card_top, card_bottom, interactive, failed)
	if message != "" and not solved and not failed:
		var mcol: Color = MUTED
		if message_kind == "warn":
			mcol = WARNING
		elif message_kind == "success":
			mcol = SUCCESS
		elif message_kind == "info":
			mcol = TEXT
		draw_string(font_mono, Vector2(12.0, msg_y + 19.0), message, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, 7, mcol)
	if solved:
		buttons.clear()
		cell_hits.clear()
		var pw: float = minf(304.0, w - 32.0)
		var px: float = (w - pw) * 0.5
		var ph: float = minf(360.0, card_bottom - card_top - 20.0)
		var py: float = card_top + maxf(10.0, (card_bottom - card_top - ph) * 0.5)
		draw_rect(Rect2(px + 4.0, py + 6.0, pw, ph), Color(0, 0, 0, 0.44), true)
		draw_rect(Rect2(px, py, pw, ph), PANEL, true)
		draw_rect(Rect2(px, py, pw, ph), GOLD, false, 1.8)
		draw_rect(Rect2(px + 7.0, py + 7.0, pw - 14.0, ph - 14.0), Color(LINE, 0.95), false, 1.0)
		var scx: float = w * 0.5
		var scy: float = py + 60.0
		draw_circle(Vector2(scx, scy), 31.0, Color(GOLD, 0.13))
		draw_arc(Vector2(scx, scy), 32.0, 0.0, TAU, 40, GOLD, 1.8, true)
		_draw_five_star(scx, scy, 20.0, GOLD)
		draw_string(font_display, Vector2(px, py + 122.0), "CHART RESTORED", HORIZONTAL_ALIGNMENT_CENTER, pw, 24, GOLD_HI)
		draw_string(font_mono, Vector2(px, py + 145.0), "EVERY LINE AND REGION AGREES", HORIZONTAL_ALIGNMENT_CENTER, pw, 8, TEXT)
		draw_string(font_mono, Vector2(px, py + 172.0), run_rating, HORIZONTAL_ALIGNMENT_CENTER, pw, 11, SUCCESS if run_rating == E.RATING_CLEAN else GOLD_HI)
		draw_string(font_mono, Vector2(px, py + 194.0), "TAPS %d  /  PAR %d" % [taps_used, int(level.get("par", 1))], HORIZONTAL_ALIGNMENT_CENTER, pw, 8, MUTED)
		draw_string(font_body, Vector2(px + 18.0, py + 220.0), "Every row, column and region holds its star.", HORIZONTAL_ALIGNMENT_CENTER, pw - 36.0, 9, MUTED)
		var by: float = py + ph - 64.0
		if is_daily:
			_button("next", Rect2(px + 22.0, by, 116.0, 46.0), "DONE", "primary", 10)
			_button("replay", Rect2(px + pw - 138.0, by, 116.0, 46.0), "AGAIN", "secondary", 10)
		else:
			_button("next", Rect2(px + 18.0, by, 82.0, 46.0), "NEXT", "primary", 9)
			_button("replay", Rect2(px + 109.0, by, 82.0, 46.0), "AGAIN", "secondary", 8)
			_button("pages", Rect2(px + 200.0, by, 82.0, 46.0), "INDEX", "secondary", 8)
		return
	if failed:
		buttons.clear()
		cell_hits.clear()
		var fw: float = minf(300.0, w - 40.0)
		var fx: float = (w - fw) * 0.5
		var fh: float = 244.0
		var fy: float = card_top + maxf(30.0, (card_bottom - card_top - fh) * 0.5)
		draw_rect(Rect2(fx + 4.0, fy + 6.0, fw, fh), Color(0, 0, 0, 0.44), true)
		draw_rect(Rect2(fx, fy, fw, fh), PANEL, true)
		draw_rect(Rect2(fx, fy, fw, fh), GOLD, false, 1.8)
		draw_string(font_display, Vector2(fx, fy + 58.0), "TAPS SPENT", HORIZONTAL_ALIGNMENT_CENTER, fw, 26, GOLD_HI)
		draw_string(font_mono, Vector2(fx, fy + 84.0), "THE CHART WAITS FOR A CLEANER LINE", HORIZONTAL_ALIGNMENT_CENTER, fw, 8, MUTED)
		draw_string(font_body, Vector2(fx + 24.0, fy + 122.0), "UNDO restores the last square and refunds one tap, or RESTART returns the opening chart.", HORIZONTAL_ALIGNMENT_CENTER, fw - 48.0, 10, TEXT)
		_button("undo", Rect2(fx + 20.0, fy + 170.0, 120.0, 46.0), "UNDO", "primary", 10)
		_button("restart", Rect2(fx + fw - 140.0, fy + 170.0, 120.0, 46.0), "RESTART", "secondary", 10)
		return
	var bw: float = minf(102.0, (w - 36.0 - 18.0) / 3.0)
	var bgap: float = 9.0
	var bx: float = (w - (bw * 3.0 + bgap * 2.0)) * 0.5
	_button("undo", Rect2(bx, ctrl_y, bw, 46.0), "UNDO", "secondary", 10)
	_button("hint", Rect2(bx + bw + bgap, ctrl_y, bw, 46.0), "HINT", "secondary", 10)
	_button("restart", Rect2(bx + (bw + bgap) * 2.0, ctrl_y, bw, 46.0), "RESTART", "secondary", 10)
