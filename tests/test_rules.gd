extends SceneTree
## Headless rule test for Compile Errors: The Star Chart (Book 15, M0/M1 core).
## Run: godot --headless --path . --quit-after 180000 --script tests/test_rules.gd

const E = preload("res://scripts/engine.gd")

var fails: int = 0
var checks: int = 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 80:
			print("FAIL ", msg)


func _init() -> void:
	var raw: String = FileAccess.get_file_as_string("res://data/levels.json")
	var parsed = JSON.parse_string(raw)
	_ck(typeof(parsed) == TYPE_DICTIONARY, "levels.json parses")
	if typeof(parsed) != TYPE_DICTIONARY:
		_finish()
		return
	var data: Dictionary = parsed
	var floors: Array = data.get("floors", [])
	var daily: Array = data.get("daily", [])
	var meta: Dictionary = data.get("meta", {})
	_ck(floors.size() == 90, "90 campaign charts")
	_ck(daily.size() == 366, "366 daily charts")
	_ck(int(meta.get("book", 0)) == 15, "Book 15 metadata")
	_ck(str(meta.get("title", "")) == "Compile Errors: The Star Chart", "title metadata")
	var chapter_titles: Array = meta.get("chapter_titles", [])
	_ck(chapter_titles.size() == 6, "6 chapter titles")
	_ck(str(meta.get("daily_start", "")) == "2027-01-01", "daily start")
	_ck(str(meta.get("daily_end", "")) == "2028-01-01", "daily end")

	for i in range(floors.size()):
		var lv: Dictionary = floors[i]
		_ck(int(lv.get("index", -1)) == i + 1, "campaign index %d" % (i + 1))
		_ck(int(lv.get("chapter", -1)) == int(i / 15), "campaign chapter %d" % (i + 1))
		_ck(int(lv.get("no", -1)) == (i % 15) + 1, "campaign no %d" % (i + 1))
		_verify_level(lv, "campaign %d" % (i + 1))
		if i in [0, 15, 45, 89]:
			_verify_hint_progress(lv, "campaign %d" % (i + 1))

	var seen_dates: Dictionary = {}
	for i in range(daily.size()):
		var d: Dictionary = daily[i]
		var date_key: String = str(d.get("date", ""))
		_ck(not seen_dates.has(date_key), "unique daily date %s" % date_key)
		seen_dates[date_key] = true
		_ck(int(d.get("day", -1)) == i + 1, "daily day %d" % (i + 1))
		_verify_level(d, "daily %d %s" % [i + 1, date_key])
	for idx in [0, 182, 365]:
		_verify_hint_progress(daily[idx], "daily index %d" % idx)
	_ck(seen_dates.has("2027-01-01"), "daily includes start date")
	_ck(seen_dates.has("2027-12-31"), "daily includes year end")
	_ck(seen_dates.has("2028-01-01"), "daily includes 366th date")

	_verify_rule_failures(floors[0])
	_verify_ratings()
	_finish()


func _finish() -> void:
	print("RULE CHECKS: %d assertions, %d failures" % [checks, fails])
	if fails == 0:
		print("RULE TEST PASS")
		quit(0)
	else:
		print("RULE TEST FAIL")
		quit(1)


func _verify_level(lv: Dictionary, label: String) -> void:
	var n: int = E.grid_size(lv)
	_ck(n >= 5 and n <= 7, label + " grid size")
	_ck(E.cell_count(lv) == n * n, label + " cell count")
	_ck(int(lv.get("stars", 0)) == 1, label + " one star per row")
	var sol_idx: Array = E.solution_indices(lv)
	var given_idx: Array = E.given_indices(lv)
	_ck(int(lv.get("par", 0)) == n - given_idx.size(), label + " par equals missing stars")
	_ck(int(lv.get("budget", 0)) == int(lv.get("par", 0)) + 10, label + " budget equals par + 10")

	var regions: Array = lv.get("regions", [])
	_ck(regions.size() == n, label + " region row count")
	var region_totals: Array = []
	for g in range(n):
		region_totals.append(0)
	for r in range(n):
		var row: Array = regions[r]
		_ck(row.size() == n, label + " region cols")
		for c in range(n):
			var gid: int = int(row[c])
			_ck(gid >= 0 and gid < n, label + " region id range")
			if gid >= 0 and gid < n:
				region_totals[gid] = int(region_totals[gid]) + 1
	for g in range(n):
		_ck(int(region_totals[g]) == n, label + " region equal size")
	_ck(E.all_region_counts(lv, E.solution_cells(lv)) == _ones(n), label + " solution region counts")

	_ck(sol_idx.size() == n, label + " solution has n stars")
	_ck(given_idx.size() >= 1 and given_idx.size() < n, label + " pinned stars present")
	for idx in given_idx:
		_ck(sol_idx.has(idx), label + " given is in solution")
	var sol_cells: Array = E.solution_cells(lv)
	_ck(E.is_solved(lv, sol_cells), label + " stored solution solves")
	_ck(E.matches_solution(lv, sol_cells), label + " matches_solution at answer")
	_ck(E.conflict_indices(lv, sol_cells).size() == 0, label + " no conflicts at answer")
	_ck(E.has_touching_stars(lv, sol_cells) == false, label + " no touching at answer")
	_ck(E.all_row_counts(lv, sol_cells) == _ones(n), label + " solution row counts")
	_ck(E.all_col_counts(lv, sol_cells) == _ones(n), label + " solution col counts")

	var start: Array = E.start_cells(lv)
	_ck(start.size() == n * n, label + " start vector size")
	_ck(E.star_count(start) == given_idx.size(), label + " start has pinned stars")
	_ck(start != sol_cells, label + " opening differs from answer")
	_ck(not E.is_solved(lv, start), label + " opening not solved")
	_ck(E.conflict_indices(lv, start).size() == 0, label + " pinned stars do not conflict")
	for idx in given_idx:
		_ck(E.is_given(lv, idx), label + " given lookup")
		_ck(E.cycle_cell(lv, start, idx) == start, label + " given cell locked")
		_ck(E.put_star(lv, start, idx) == start, label + " given put_star locked")

	var empty_idx: int = -1
	for idx in range(n * n):
		if int(start[idx]) == E.EMPTY:
			empty_idx = idx
			break
	_ck(empty_idx >= 0, label + " has an empty cell")
	if empty_idx >= 0:
		var s1: Array = E.cycle_cell(lv, start, empty_idx)
		_ck(int(s1[empty_idx]) == E.STAR, label + " empty cycles to star")
		var s2: Array = E.cycle_cell(lv, s1, empty_idx)
		_ck(int(s2[empty_idx]) == E.CROSS, label + " star cycles to cross")
		var s3: Array = E.cycle_cell(lv, s2, empty_idx)
		_ck(int(s3[empty_idx]) == E.EMPTY, label + " cross cycles to empty")
		_ck(E.cycle_cell(lv, start, -1) == start, label + " invalid index ignored")
		_ck(E.cycle_cell(lv, start, n * n + 5) == start, label + " out of range ignored")


func _ones(n: int) -> Array:
	var out: Array = []
	for i in range(n):
		out.append(1)
	return out


func _verify_hint_progress(lv: Dictionary, label: String) -> void:
	var n: int = E.grid_size(lv)
	var cells: Array = E.start_cells(lv)
	var steps: int = 0
	while not E.is_solved(lv, cells) and steps < n + 2:
		var idx: int = E.find_hint_index(lv, cells)
		_ck(idx >= 0, label + " hint index available")
		if idx < 0:
			break
		var before: int = E.star_count(cells)
		cells = E.apply_hint(lv, cells)
		_ck(E.star_count(cells) == before + 1, label + " hint adds one star")
		steps += 1
	_ck(E.is_solved(lv, cells), label + " hint progression solves")
	_ck(steps <= n, label + " hint uses at most n steps")
	_ck(E.find_hint_index(lv, cells) == -1, label + " no hint after solve")


func _verify_rule_failures(lv: Dictionary) -> void:
	var n: int = E.grid_size(lv)
	var sol: Array = E.solution_cells(lv)
	var start: Array = E.start_cells(lv)
	var sol_idx: Array = E.solution_indices(lv)
	var given_idx: Array = E.given_indices(lv)

	_ck(not E.is_solved(lv, []), "empty vector rejected")
	_ck(not E.is_solved(lv, sol.slice(0, sol.size() - 1)), "short vector rejected")
	_ck(not E.matches_solution(lv, start), "opening does not match answer")

	var missing: Array = sol.duplicate()
	var removed_idx: int = -1
	for idx in sol_idx:
		if not given_idx.has(idx):
			removed_idx = int(idx)
			break
	_ck(removed_idx >= 0, "non-given solution star exists")
	if removed_idx >= 0:
		missing[removed_idx] = E.EMPTY
		_ck(not E.is_solved(lv, missing), "missing star not solved")
		_ck(E.conflict_indices(lv, missing).size() == 0, "missing star makes no conflict")

	var row_dup: Array = sol.duplicate()
	var row0: int = 0
	for c in range(n):
		var idx2: int = row0 * n + c
		if int(row_dup[idx2]) == E.EMPTY:
			row_dup[idx2] = E.STAR
			break
	_ck(E.row_stars(lv, row_dup, row0) == 2, "row duplicate count")
	_ck(not E.is_solved(lv, row_dup), "row duplicate not solved")
	_ck(E.conflict_indices(lv, row_dup).size() >= 2, "row duplicate flags cells")

	var col_dup: Array = sol.duplicate()
	var col0: int = int(sol_idx[0]) % n
	for r in range(n):
		var idx3: int = r * n + col0
		if int(col_dup[idx3]) == E.EMPTY:
			col_dup[idx3] = E.STAR
			break
	_ck(E.col_stars(lv, col_dup, col0) == 2, "column duplicate count")
	_ck(not E.is_solved(lv, col_dup), "column duplicate not solved")
	_ck(E.conflict_indices(lv, col_dup).size() >= 2, "column duplicate flags cells")

	var reg_dup: Array = sol.duplicate()
	var reg_id: int = E.region_at(lv, int(sol_idx[0]))
	for idx4 in range(n * n):
		if E.region_at(lv, idx4) == reg_id and int(reg_dup[idx4]) == E.EMPTY:
			reg_dup[idx4] = E.STAR
			break
	_ck(E.region_stars(lv, reg_dup, reg_id) == 2, "region duplicate count")
	_ck(not E.is_solved(lv, reg_dup), "region duplicate not solved")
	_ck(E.conflict_indices(lv, reg_dup).size() >= 2, "region duplicate flags cells")

	var touch: Array = start.duplicate()
	var anchor: int = int(sol_idx[0])
	var ar: int = int(anchor / n)
	var ac: int = anchor % n
	var neighbour: int = -1
	for delta in [[1, 1], [1, 0], [0, 1], [-1, 1], [1, -1]]:
		var nr: int = ar + int(delta[0])
		var nc: int = ac + int(delta[1])
		if nr >= 0 and nr < n and nc >= 0 and nc < n and not given_idx.has(nr * n + nc):
			neighbour = nr * n + nc
			break
	_ck(neighbour >= 0, "touch test neighbour available")
	if neighbour >= 0:
		touch[anchor] = E.STAR
		touch[neighbour] = E.STAR
		_ck(E.has_touching_stars(lv, touch), "touching stars detected")
		var pairs: Array = E.touching_pairs(lv, touch)
		_ck(pairs.size() >= 1, "touching pairs listed")
		var conflicts: Array = E.conflict_indices(lv, touch)
		_ck(conflicts.has(anchor) and conflicts.has(neighbour), "touching stars flagged")
		_ck(not E.is_solved(lv, touch), "touching state not solved")
		_ck(E.star_count(touch) > E.star_count(start), "extra star added")

	var wrong: Array = start.duplicate()
	for idx5 in range(n * n):
		if int(wrong[idx5]) == E.EMPTY and not sol_idx.has(idx5):
			wrong[idx5] = E.STAR
			break
	_ck(not E.is_solved(lv, wrong), "wrong extra star not solved")
	_ck(not E.matches_solution(lv, wrong), "wrong extra star mismatches")
	_ck(E.progress(lv, start) == "STARS %d/%d" % [given_idx.size(), n], "start progress string")
	_ck(E.progress(lv, sol) == "STARS %d/%d" % [n, n], "solved progress string")


func _verify_ratings() -> void:
	_ck(E.rating_for(5, 5, 15) == E.RATING_CLEAN, "clean at par")
	_ck(E.rating_for(6, 5, 15) == E.RATING_STEADY, "steady over par")
	_ck(E.rating_for(11, 5, 15) == E.RATING_STEADY, "steady at par plus six")
	_ck(E.rating_for(12, 5, 15) == E.RATING_LATE, "late above steady")
	_ck(E.rating_for(15, 5, 15) == E.RATING_LATE, "late at budget")
	_ck(E.rating_for(16, 5, 15) == E.RATING_OVER, "over budget rating")
	_ck(E.can_tap(14, 15), "can tap below budget")
	_ck(not E.can_tap(15, 15), "cannot tap at budget")
	_ck(not E.can_tap(16, 15), "cannot tap over budget")
