extends RefCounted
## Pure rules for Compile Errors: The Star Chart (Book 15).
## A chart is an n x n grid of connected regions. Every row, every column and
## every region must hold exactly one star, and no two stars may touch even
## diagonally. Pinned `given` cells are pre-filled stars that cannot be cycled.
## Cell state: 0 = empty, 1 = star, 2 = cross.

const RATING_CLEAN := "STRAIGHT CHART"
const RATING_STEADY := "STEADY CHART"
const RATING_LATE := "CLOUDED CHART"
const RATING_OVER := "OFF THE CHART"

const EMPTY := 0
const STAR := 1
const CROSS := 2


static func grid_size(level: Dictionary) -> int:
	return int(level.get("n", 0))


static func cell_count(level: Dictionary) -> int:
	var n: int = grid_size(level)
	return n * n


static func region_at(level: Dictionary, idx: int) -> int:
	var n: int = grid_size(level)
	if n <= 0 or idx < 0 or idx >= n * n:
		return -1
	var regions: Array = level.get("regions", [])
	var r: int = int(idx / n)
	var c: int = idx % n
	if r < 0 or r >= regions.size():
		return -1
	var row: Array = regions[r]
	if c < 0 or c >= row.size():
		return -1
	return int(row[c])


static func given_indices(level: Dictionary) -> Array:
	var out: Array = []
	var n: int = grid_size(level)
	for pair in level.get("given", []):
		var p: Array = pair
		if p.size() == 2:
			var r: int = int(p[0])
			var c: int = int(p[1])
			if r >= 0 and r < n and c >= 0 and c < n:
				out.append(r * n + c)
	out.sort()
	return out


static func solution_indices(level: Dictionary) -> Array:
	var out: Array = []
	var n: int = grid_size(level)
	for pair in level.get("solution", []):
		var p: Array = pair
		if p.size() == 2:
			var r: int = int(p[0])
			var c: int = int(p[1])
			if r >= 0 and r < n and c >= 0 and c < n:
				out.append(r * n + c)
	out.sort()
	return out


static func is_given(level: Dictionary, idx: int) -> bool:
	return given_indices(level).has(idx)


static func start_cells(level: Dictionary) -> Array:
	var out: Array = []
	for i in range(cell_count(level)):
		out.append(EMPTY)
	for idx in given_indices(level):
		out[int(idx)] = STAR
	return out


static func solution_cells(level: Dictionary) -> Array:
	var out: Array = []
	for i in range(cell_count(level)):
		out.append(EMPTY)
	for idx in solution_indices(level):
		out[int(idx)] = STAR
	return out


static func cell_state(cells: Array, idx: int) -> int:
	if idx < 0 or idx >= cells.size():
		return EMPTY
	return int(cells[idx])


static func is_star(cells: Array, idx: int) -> bool:
	return cell_state(cells, idx) == STAR


static func is_cross(cells: Array, idx: int) -> bool:
	return cell_state(cells, idx) == CROSS


static func star_count(cells: Array) -> int:
	var total: int = 0
	for v in cells:
		if int(v) == STAR:
			total += 1
	return total


static func cycle_cell(level: Dictionary, cells: Array, idx: int) -> Array:
	var out: Array = []
	for v in cells:
		out.append(int(v))
	var total: int = cell_count(level)
	if idx < 0 or idx >= total or out.size() != total:
		return out
	if is_given(level, idx):
		return out
	var cur: int = int(out[idx])
	if cur == EMPTY:
		out[idx] = STAR
	elif cur == STAR:
		out[idx] = CROSS
	else:
		out[idx] = EMPTY
	return out


static func put_star(level: Dictionary, cells: Array, idx: int) -> Array:
	var out: Array = []
	for v in cells:
		out.append(int(v))
	var total: int = cell_count(level)
	if idx < 0 or idx >= total or out.size() != total:
		return out
	if is_given(level, idx):
		return out
	out[idx] = STAR
	return out


static func row_stars(level: Dictionary, cells: Array, r: int) -> int:
	var n: int = grid_size(level)
	var total: int = 0
	if r < 0 or r >= n:
		return 0
	for c in range(n):
		var idx: int = r * n + c
		if idx < cells.size() and int(cells[idx]) == STAR:
			total += 1
	return total


static func col_stars(level: Dictionary, cells: Array, c: int) -> int:
	var n: int = grid_size(level)
	var total: int = 0
	if c < 0 or c >= n:
		return 0
	for r in range(n):
		var idx: int = r * n + c
		if idx < cells.size() and int(cells[idx]) == STAR:
			total += 1
	return total


static func region_stars(level: Dictionary, cells: Array, region_id: int) -> int:
	var n: int = grid_size(level)
	var total: int = 0
	for r in range(n):
		for c in range(n):
			var idx: int = r * n + c
			if region_at(level, idx) == region_id and idx < cells.size() and int(cells[idx]) == STAR:
				total += 1
	return total


static func all_row_counts(level: Dictionary, cells: Array) -> Array:
	var out: Array = []
	for r in range(grid_size(level)):
		out.append(row_stars(level, cells, r))
	return out


static func all_col_counts(level: Dictionary, cells: Array) -> Array:
	var out: Array = []
	for c in range(grid_size(level)):
		out.append(col_stars(level, cells, c))
	return out


static func all_region_counts(level: Dictionary, cells: Array) -> Array:
	var out: Array = []
	for g in range(grid_size(level)):
		out.append(region_stars(level, cells, g))
	return out


static func touching_pairs(level: Dictionary, cells: Array) -> Array:
	var n: int = grid_size(level)
	var stars: Array = []
	for idx in range(min(cells.size(), n * n)):
		if int(cells[idx]) == STAR:
			stars.append(idx)
	var pairs: Array = []
	for i in range(stars.size()):
		for j in range(i + 1, stars.size()):
			var a: int = int(stars[i])
			var b: int = int(stars[j])
			var ar: int = int(a / n)
			var ac: int = a % n
			var br: int = int(b / n)
			var bc: int = b % n
			if abs(ar - br) <= 1 and abs(ac - bc) <= 1:
				pairs.append([a, b])
	return pairs


static func has_touching_stars(level: Dictionary, cells: Array) -> bool:
	return touching_pairs(level, cells).size() > 0


static func conflict_indices(level: Dictionary, cells: Array) -> Array:
	var n: int = grid_size(level)
	var marked: Dictionary = {}
	if cells.size() != n * n or n <= 0:
		return []
	for r in range(n):
		var row: Array = []
		for c in range(n):
			var idx: int = r * n + c
			if int(cells[idx]) == STAR:
				row.append(idx)
		if row.size() > 1:
			for idx in row:
				marked[int(idx)] = true
	for c in range(n):
		var col: Array = []
		for r in range(n):
			var idx: int = r * n + c
			if int(cells[idx]) == STAR:
				col.append(idx)
		if col.size() > 1:
			for idx in col:
				marked[int(idx)] = true
	for g in range(n):
		var reg: Array = []
		for idx in range(n * n):
			if region_at(level, idx) == g and int(cells[idx]) == STAR:
				reg.append(idx)
		if reg.size() > 1:
			for idx in reg:
				marked[int(idx)] = true
	for pair in touching_pairs(level, cells):
		var p: Array = pair
		marked[int(p[0])] = true
		marked[int(p[1])] = true
	var out: Array = marked.keys()
	out.sort()
	return out


static func is_solved(level: Dictionary, cells: Array) -> bool:
	var n: int = grid_size(level)
	if n <= 0 or cells.size() != n * n:
		return false
	if star_count(cells) != n:
		return false
	for r in range(n):
		if row_stars(level, cells, r) != 1:
			return false
	for c in range(n):
		if col_stars(level, cells, c) != 1:
			return false
	for g in range(n):
		if region_stars(level, cells, g) != 1:
			return false
	if has_touching_stars(level, cells):
		return false
	for idx in given_indices(level):
		if int(cells[int(idx)]) != STAR:
			return false
	return true


static func matches_solution(level: Dictionary, cells: Array) -> bool:
	var n: int = grid_size(level)
	if n <= 0 or cells.size() != n * n:
		return false
	var actual: Array = []
	var expected: Array = solution_indices(level)
	for idx in range(n * n):
		if int(cells[idx]) == STAR:
			actual.append(idx)
	return actual == expected


static func find_hint_index(level: Dictionary, cells: Array) -> int:
	var n: int = grid_size(level)
	if n <= 0 or cells.size() != n * n:
		return -1
	for idx in solution_indices(level):
		if int(cells[int(idx)]) != STAR:
			return int(idx)
	return -1


static func apply_hint(level: Dictionary, cells: Array) -> Array:
	var idx: int = find_hint_index(level, cells)
	if idx < 0:
		var copy: Array = []
		for v in cells:
			copy.append(int(v))
		return copy
	return put_star(level, cells, idx)


static func can_tap(taps: int, budget: int) -> bool:
	return taps < budget


static func rating_for(taps: int, par: int, budget: int) -> String:
	if taps <= par:
		return RATING_CLEAN
	if taps <= par + 6:
		return RATING_STEADY
	if taps <= budget:
		return RATING_LATE
	return RATING_OVER


static func progress(level: Dictionary, cells: Array) -> String:
	var n: int = grid_size(level)
	var placed: int = 0
	for idx in solution_indices(level):
		if idx < cells.size() and int(cells[int(idx)]) == STAR:
			placed += 1
	return "STARS %d/%d" % [placed, n]


static func rating_rank(r: String) -> int:
	if r == RATING_CLEAN:
		return 3
	if r == RATING_STEADY:
		return 2
	if r == RATING_LATE:
		return 1
	return 0


static func count_solved(levels: Array, solved: Dictionary) -> int:
	var total: int = 0
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		var key: String = str(int(lv.get("id", i + 1)))
		if bool(solved.get(key, false)):
			total += 1
	return total


static func first_unsolved(levels: Array, solved: Dictionary) -> int:
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		var key: String = str(int(lv.get("id", i + 1)))
		if not bool(solved.get(key, false)):
			return i
	return 0


static func count_seen_notes(notes: Array, seen: Dictionary) -> int:
	var total: int = 0
	for nd in notes:
		var d: Dictionary = nd
		if bool(seen.get(str(d.get("id", "")), false)):
			total += 1
	return total
