class_name BoardView
extends Control
## Custom-drawn tactical stealth-grid board with obsidian/gold aesthetic, smooth animations, and hazards.

signal level_cleared(turns: int, deaths_here: int, move_log: String)
signal player_died(deaths_here: int)
signal state_updated(turns: int, keys_left: int, dashes_left: int, dash_armed: bool, deaths_here: int)

const C_BG := Color(0.05, 0.06, 0.10)
const C_FLOOR := Color(0.09, 0.12, 0.18)
const C_FLOOR_ALT := Color(0.10, 0.14, 0.21)
const C_WALL := Color(0.17, 0.21, 0.30)
const C_WALL_TOP := Color(0.24, 0.29, 0.40)
const C_GOLD := Color(1.0, 0.82, 0.28)
const C_CYAN := Color(0.18, 0.90, 1.0)
const C_RED := Color(1.0, 0.18, 0.33)
const C_GREEN := Color(0.22, 0.92, 0.54)
const C_AMBER := Color(1.0, 0.62, 0.16)

var grid: Array[String] = []
var grid_w: int = 0
var grid_h: int = 0
var guards: Array = []
var lasers: Array = []
var keys_total: Array[Vector2i] = []
var keys_collected: Dictionary = {}
var cracks: Dictionary = {}
var broken: Dictionary = {}
var door_open: bool = false
var start_pos: Vector2i = Vector2i.ZERO
var exit_pos: Vector2i = Vector2i.ZERO
var player_pos: Vector2i = Vector2i.ZERO
var player_visual: Vector2 = Vector2.ZERO
var dash_armed: bool = false
var dashes_left: int = 1
var initial_dashes: int = 1
var turns: int = 0
var deaths_here: int = 0
var move_log: String = ""
var level_cfg: Dictionary = {}

var _dead_flash: float = 0.0
var _shake: float = 0.0
var _pulse: float = 0.0
var _dead_lock: float = 0.0
var _tile_size: float = 64.0
var _origin: Vector2 = Vector2.ZERO
var _swipe_start: Vector2 = Vector2.ZERO
var _swiping: bool = false
var _particles: Array[Dictionary] = []

func load_level(cfg: Dictionary, reset_deaths: bool = true) -> void:
	level_cfg = cfg
	grid.clear()
	for row in cfg["map"]:
		grid.append(String(row))
	grid_h = grid.size()
	grid_w = grid[0].length()
	guards = cfg.get("guards", [])
	lasers = cfg.get("lasers", [])
	initial_dashes = int(cfg.get("dashes", 1))
	if reset_deaths:
		deaths_here = 0
	restart_level(false)

func restart_level(count_death: bool = false) -> void:
	if count_death:
		deaths_here += 1
		GameData.total_deaths += 1
		GameData.save()
	keys_total.clear()
	keys_collected.clear()
	cracks.clear()
	broken.clear()
	door_open = false
	turns = 0
	dashes_left = initial_dashes
	dash_armed = false
	move_log = ""
	_dead_lock = 0.0

	for y in grid_h:
		for x in grid_w:
			var ch := grid[y][x]
			if ch == "S":
				start_pos = Vector2i(x, y)
			elif ch == "E":
				exit_pos = Vector2i(x, y)
			elif ch == "K":
				keys_total.append(Vector2i(x, y))
			elif ch == "C":
				cracks[Vector2i(x, y)] = true

	player_pos = start_pos
	player_visual = Vector2(player_pos)
	_emit_state()
	queue_redraw()

func toggle_dash() -> void:
	if _dead_lock > 0.0 or dashes_left <= 0:
		return
	dash_armed = not dash_armed
	SFX.play("click", -4.0, 1.25 if dash_armed else 0.9)
	_emit_state()
	queue_redraw()

func attempt_action(dx: int, dy: int, is_wait: bool = false) -> void:
	if _dead_lock > 0.0 or grid.is_empty():
		return
	var is_dash := (not is_wait) and dash_armed and dashes_left > 0
	var step := 2 if is_dash else 1
	var target := player_pos if is_wait else (player_pos + Vector2i(dx * step, dy * step))

	if not is_wait:
		if target.x < 0 or target.x >= grid_w or target.y < 0 or target.y >= grid_h:
			dash_armed = false
			_emit_state()
			return
		var ch := grid[target.y][target.x]
		if ch == "#" or (ch == "D" and not door_open) or broken.has(target):
			SFX.play("click", -8.0, 0.5)
			dash_armed = false
			_emit_state()
			return

	var prev := player_pos
	player_pos = target
	turns += 1
	GameData.total_turns += 1

	var tag := "W" if is_wait else (("D" if is_dash else "") + _dir_char(dx, dy))
	move_log += tag

	if (not is_wait) and cracks.has(prev):
		broken[prev] = true
		_spawn_burst(_tile_center(prev), C_AMBER, 10)

	if is_dash:
		dashes_left -= 1
		dash_armed = false
		SFX.play("dash", -1.0)
		_spawn_burst(_tile_center(prev), C_CYAN, 14)
	elif is_wait:
		SFX.play("wait", -6.0)
	else:
		SFX.play("step", -5.0, randf_range(0.92, 1.08))

	var land := grid[player_pos.y][player_pos.x]
	if land == "P" and not door_open:
		door_open = true
		SFX.play("plate", -1.0)
		_spawn_burst(_tile_center(player_pos), C_GREEN, 16)
	if land == "K" and not keys_collected.has(player_pos):
		keys_collected[player_pos] = true
		SFX.play("key", -1.0)
		_spawn_burst(_tile_center(player_pos), C_CYAN, 18)

	if _is_lethal(player_pos, turns):
		_trigger_death()
		return

	if player_pos == exit_pos and keys_collected.size() >= keys_total.size():
		SFX.play("win", 0.0)
		_spawn_burst(_tile_center(player_pos), C_GOLD, 28)
		_emit_state()
		level_cleared.emit(turns, deaths_here, move_log)
		queue_redraw()
		return

	_emit_state()
	queue_redraw()

func _trigger_death() -> void:
	SFX.play("die", 0.0, randf_range(0.9, 1.1))
	_dead_flash = 0.85
	_shake = 14.0
	_dead_lock = 0.24
	_spawn_burst(_tile_center(player_pos), C_RED, 26)
	deaths_here += 1
	GameData.total_deaths += 1
	GameData.save()
	player_died.emit(deaths_here)
	queue_redraw()

func _dir_char(dx: int, dy: int) -> String:
	if dx > 0: return "R"
	if dx < 0: return "L"
	if dy > 0: return "D"
	return "U"

func _guard_state(g: Dictionary, t: int) -> Dictionary:
	var path: Array = g["path"]
	var l := path.size()
	if l == 1:
		return {"pos": Vector2i(path[0][0], path[0][1]), "dir": Vector2i(0, 1)}
	var cyc := 2 * (l - 1)
	var idx := t % cyc
	var cur: Array
	var nxt: Array
	if idx < l:
		cur = path[idx]
		nxt = path[mini(idx + 1, l - 1)] if idx < l - 1 else path[idx - 1]
	else:
		var r := cyc - idx
		cur = path[r]
		nxt = path[maxi(r - 1, 0)]
	return {
		"pos": Vector2i(int(cur[0]), int(cur[1])),
		"dir": Vector2i(int(nxt[0]) - int(cur[0]), int(nxt[1]) - int(cur[1])),
	}

func _laser_active(l: Dictionary, t: int) -> bool:
	var per := int(l["period"])
	var on_list: Array = l["on"]
	return on_list.has(t % per)

func _is_lethal(p: Vector2i, t: int) -> bool:
	if broken.has(p):
		return true
	for l in lasers:
		if _laser_active(l, t):
			for c in l["cells"]:
				if Vector2i(int(c[0]), int(c[1])) == p:
					return true
	for g in guards:
		var gs := _guard_state(g, t)
		var gp: Vector2i = gs["pos"]
		var gd: Vector2i = gs["dir"]
		if p == gp:
			return true
		for s in range(1, int(g.get("vision", 1)) + 1):
			var vp := gp + gd * s
			if vp.x < 0 or vp.x >= grid_w or vp.y < 0 or vp.y >= grid_h:
				break
			var ch := grid[vp.y][vp.x]
			if ch == "#" or (ch == "D" and not door_open):
				break
			if p == vp:
				return true
	return false

func _emit_state() -> void:
	var keys_left := maxi(0, keys_total.size() - keys_collected.size())
	state_updated.emit(turns, keys_left, dashes_left, dash_armed, deaths_here)

func _process(delta: float) -> void:
	_pulse += delta * 4.2
	player_visual = player_visual.lerp(Vector2(player_pos), minf(1.0, delta * 18.0))
	if _dead_flash > 0.0:
		_dead_flash = maxf(0.0, _dead_flash - delta * 3.0)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 48.0)
	if _dead_lock > 0.0:
		_dead_lock -= delta
		if _dead_lock <= 0.0:
			restart_level(false)
	for i in range(_particles.size() - 1, -1, -1):
		var pt: Dictionary = _particles[i]
		pt["pos"] += pt["vel"] * delta
		pt["life"] -= delta * 2.2
		if float(pt["life"]) <= 0.0:
			_particles.remove_at(i)
	queue_redraw()

func _spawn_burst(at: Vector2, color: Color, count: int) -> void:
	for i in count:
		var ang := randf() * TAU
		var spd := randf_range(55.0, 210.0)
		_particles.append({"pos": at, "vel": Vector2(cos(ang), sin(ang)) * spd, "color": color, "life": 1.0})

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_swipe_start = event.position
			_swiping = true
		elif _swiping:
			_swiping = false
			_handle_swipe(event.position - _swipe_start)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_swipe_start = event.position
			_swiping = true
		elif _swiping:
			_swiping = false
			_handle_swipe(event.position - _swipe_start)

func _handle_swipe(delta: Vector2) -> void:
	if delta.length() < 26.0:
		return
	if absf(delta.x) > absf(delta.y):
		attempt_action(1 if delta.x > 0.0 else -1, 0)
	else:
		attempt_action(0, 1 if delta.y > 0.0 else -1)

func _tile_center(p: Vector2i) -> Vector2:
	return _origin + (Vector2(p) + Vector2(0.5, 0.5)) * _tile_size

func _draw() -> void:
	if grid.is_empty():
		return
	var pad := 18.0
	var avail := size - Vector2(pad * 2.0, pad * 2.0)
	_tile_size = floorf(minf(avail.x / float(grid_w), avail.y / float(grid_h)))
	var board_sz := Vector2(_tile_size * grid_w, _tile_size * grid_h)
	var shake_off := Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	_origin = (size - board_sz) * 0.5 + shake_off

	# Soft glow border behind board
	draw_rect(Rect2(_origin - Vector2(6, 6), board_sz + Vector2(12, 12)), Color(0.18, 0.24, 0.36, 0.35), true)

	# 1. Tiles
	for y in grid_h:
		for x in grid_w:
			var p := Vector2i(x, y)
			var r := Rect2(_origin + Vector2(x, y) * _tile_size, Vector2(_tile_size, _tile_size))
			var inner := r.grow(-2.0)
			var ch := grid[y][x]
			if ch == "#":
				draw_rect(inner, C_WALL)
				draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.26)), C_WALL_TOP)
			elif broken.has(p):
				draw_rect(inner, Color(0.02, 0.02, 0.04))
				draw_rect(inner.grow(-6.0), Color(0.25, 0.05, 0.08, 0.45), false, 1.5)
			else:
				var fc := C_FLOOR if (x + y) % 2 == 0 else C_FLOOR_ALT
				draw_rect(inner, fc)
				if ch == "C":
					draw_line(inner.position + Vector2(8, 8), inner.end - Vector2(8, 8), C_AMBER * 0.55, 2.0)
					draw_line(Vector2(inner.end.x - 8, inner.position.y + 8), Vector2(inner.position.x + 8, inner.end.y - 8), C_AMBER * 0.45, 2.0)
				elif ch == "P":
					var pc := C_GREEN if door_open else Color(0.22, 0.92, 0.54, 0.72 + sin(_pulse) * 0.2)
					draw_circle(r.get_center(), _tile_size * 0.28, pc)
					draw_circle(r.get_center(), _tile_size * 0.16, C_BG)
				elif ch == "D":
					if door_open:
						draw_rect(inner.grow(-4.0), Color(0.22, 0.92, 0.54, 0.25), false, 2.0)
					else:
						draw_rect(inner, Color(0.32, 0.36, 0.46))
						draw_rect(inner.grow(-6.0), C_GREEN * 0.85, false, 2.5)
				elif ch == "E":
					var unlocked := keys_collected.size() >= keys_total.size()
					var ec := C_GOLD if unlocked else Color(0.45, 0.42, 0.36)
					draw_rect(inner.grow(-3.0), Color(ec.r, ec.g, ec.b, 0.18 + (0.14 * sin(_pulse) if unlocked else 0.0)))
					draw_rect(inner.grow(-5.0), ec, false, 3.0)
					draw_string(ThemeDB.fallback_font, r.get_center() + Vector2(-14, 7), "$1K" if unlocked else "LOCK", HORIZONTAL_ALIGNMENT_CENTER, 32, int(_tile_size * 0.24), ec)
				elif ch == "K" and not keys_collected.has(p):
					var glow := 0.75 + sin(_pulse * 1.3) * 0.25
					draw_circle(r.get_center(), _tile_size * 0.24, Color(0.18, 0.90, 1.0, 0.25 * glow))
					draw_circle(r.get_center(), _tile_size * 0.13, C_CYAN)

	# 2. Lasers (active + next-turn warning outline)
	for l in lasers:
		var active := _laser_active(l, turns)
		var next_on := _laser_active(l, turns + 1)
		for c in l["cells"]:
			var p := Vector2i(int(c[0]), int(c[1]))
			var r := Rect2(_origin + Vector2(p) * _tile_size, Vector2(_tile_size, _tile_size)).grow(-4.0)
			if active:
				draw_rect(r, Color(1.0, 0.14, 0.28, 0.42))
				draw_rect(r, C_RED, false, 2.5)
			elif next_on:
				draw_rect(r.grow(-5.0), Color(1.0, 0.25, 0.35, 0.45), false, 1.8)

	# 3. Guard vision cones + guard bodies
	for g in guards:
		var gs := _guard_state(g, turns)
		var gp: Vector2i = gs["pos"]
		var gd: Vector2i = gs["dir"]
		for s in range(1, int(g.get("vision", 1)) + 1):
			var vp := gp + gd * s
			if vp.x < 0 or vp.x >= grid_w or vp.y < 0 or vp.y >= grid_h:
				break
			var ch := grid[vp.y][vp.x]
			if ch == "#" or (ch == "D" and not door_open):
				break
			var vr := Rect2(_origin + Vector2(vp) * _tile_size, Vector2(_tile_size, _tile_size)).grow(-5.0)
			draw_rect(vr, Color(1.0, 0.56, 0.12, 0.26))
		var gc := _tile_center(gp)
		draw_circle(gc, _tile_size * 0.30, C_AMBER)
		draw_circle(gc + Vector2(gd) * _tile_size * 0.16, _tile_size * 0.08, C_RED)

	# 4. Player
	var pc := _origin + (player_visual + Vector2(0.5, 0.5)) * _tile_size
	if dash_armed:
		draw_circle(pc, _tile_size * 0.44, Color(0.18, 0.90, 1.0, 0.28 + sin(_pulse * 2.0) * 0.12))
	draw_circle(pc, _tile_size * 0.31, Color(1, 1, 1, 0.95))
	draw_circle(pc, _tile_size * 0.19, C_CYAN if dash_armed else C_GOLD)

	# 5. Particles
	for pt in _particles:
		var c: Color = pt["color"]
		c.a = maxf(0.0, float(pt["life"]))
		draw_circle(pt["pos"], 4.0 * float(pt["life"]) + 1.5, c)

	# 6. Death flash overlay
	if _dead_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.12, 0.22, _dead_flash * 0.35))

