extends Control
## Main shell for ONE WRONG MOVE: Menu, $1,000 Bounty Rules, Level Select, Gameplay, and Claim Proof screen.

const LevelsScript := preload("res://scripts/levels.gd")
const BoardViewScript := preload("res://scripts/board_view.gd")

const C_BG := Color(0.04, 0.05, 0.09)
const C_GOLD := Color(1.0, 0.82, 0.28)
const C_CYAN := Color(0.18, 0.90, 1.0)
const C_RED := Color(1.0, 0.24, 0.36)

var _menu_screen: Control
var _game_screen: Control
var _terms_modal: PanelContainer
var _claim_modal: PanelContainer

var _board: BoardView
var _lvl_title: Label
var _lvl_hint: Label
var _stats_lbl: Label
var _dash_btn: Button
var _claim_text: Label
var _level_idx: int = 0
var _playing: bool = false
var _dpad_box: Control

func _ready() -> void:
	_build_bg()
	_build_menu()
	_build_game()
	_build_terms_modal()
	_build_claim_modal()
	_show_menu()

func _process(delta: float) -> void:
	if _playing:
		GameData.total_time_sec += delta

func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	if event.is_action_pressed("move_up"): _board.attempt_action(0, -1)
	elif event.is_action_pressed("move_down"): _board.attempt_action(0, 1)
	elif event.is_action_pressed("move_left"): _board.attempt_action(-1, 0)
	elif event.is_action_pressed("move_right"): _board.attempt_action(1, 0)
	elif event.is_action_pressed("wait_turn"): _board.attempt_action(0, 0, true)
	elif event.is_action_pressed("dash"): _board.toggle_dash()
	elif event.is_action_pressed("restart"): _board.restart_level(true)

func _build_bg() -> void:
	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

func _build_menu() -> void:
	_menu_screen = VBoxContainer.new()
	_menu_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_screen.add_theme_constant_override("separation", 18)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 32)
	m.add_theme_constant_override("margin_right", 32)
	m.add_theme_constant_override("margin_top", 56)
	m.add_theme_constant_override("margin_bottom", 36)
	add_child(m)
	m.add_child(_menu_screen)

	# Bounty Badge
	var badge := _panel(Color(0.22, 0.16, 0.04), C_GOLD, 2)
	var b_lbl := Label.new()
	b_lbl.text = "★  $1,000 BOUNTY CHALLENGE  ★"
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.add_theme_font_size_override("font_size", 20)
	b_lbl.add_theme_color_override("font_color", C_GOLD)
	badge.add_child(b_lbl)
	_menu_screen.add_child(badge)

	var title := Label.new()
	title.text = "ONE WRONG\nMOVE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color.WHITE)
	_menu_screen.add_child(title)

	var sub := Label.new()
	sub.text = "Beat all 10 verified stealth-grid vaults.\nZero RNG. Pure strategy. One mistake kills you."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.68, 0.76, 0.88))
	_menu_screen.add_child(sub)

	var play_b := _btn("PLAY — ENTER THE VAULT", C_GOLD, Color(0.06, 0.06, 0.08), 22, 66)
	play_b.pressed.connect(func(): _start_level(mini(GameData.max_unlocked_level, LevelsScript.DATA.size() - 1)))
	_menu_screen.add_child(play_b)

	var rules_b := _btn("$1,000 CONTEST RULES & TERMS", Color(0.12, 0.16, 0.24), C_GOLD, 16, 50)
	rules_b.pressed.connect(func(): _terms_modal.visible = true)
	_menu_screen.add_child(rules_b)

	if GameData.completed_all:
		var claim_b := _btn("VIEW $1,000 CLAIM PROOF CODE", C_CYAN, Color(0.04, 0.06, 0.10), 17, 50)
		claim_b.pressed.connect(_open_claim)
		_menu_screen.add_child(claim_b)

	# Level grid
	var lvl_hdr := Label.new()
	lvl_hdr.text = "SELECT LEVEL (1–10)"
	lvl_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_hdr.add_theme_font_size_override("font_size", 15)
	lvl_hdr.add_theme_color_override("font_color", Color(0.65, 0.72, 0.84))
	_menu_screen.add_child(lvl_hdr)

	var grid_c := GridContainer.new()
	grid_c.columns = 5
	grid_c.add_theme_constant_override("h_separation", 10)
	grid_c.add_theme_constant_override("v_separation", 10)
	grid_c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_screen.add_child(grid_c)
	for i in LevelsScript.DATA.size():
		var unlocked := i <= GameData.max_unlocked_level
		var b := _btn(str(i + 1), Color(0.14, 0.20, 0.30) if unlocked else Color(0.09, 0.10, 0.14), Color.WHITE if unlocked else Color(0.4, 0.45, 0.52), 18, 56)
		b.custom_minimum_size = Vector2(96, 56)
		b.disabled = not unlocked
		b.pressed.connect(_start_level.bind(i))
		grid_c.add_child(b)

func _build_game() -> void:
	_game_screen = VBoxContainer.new()
	_game_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game_screen.add_theme_constant_override("separation", 8)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 22)
	m.add_theme_constant_override("margin_bottom", 22)
	add_child(m)
	m.add_child(_game_screen)
	_game_screen.visible = false

	# Top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	_game_screen.add_child(top)

	var menu_b := _btn("←", Color(0.12, 0.16, 0.24), Color.WHITE, 20, 48)
	menu_b.custom_minimum_size = Vector2(56, 48)
	menu_b.pressed.connect(_show_menu)
	top.add_child(menu_b)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lvl_title = Label.new()
	_lvl_title.add_theme_font_size_override("font_size", 20)
	_lvl_title.add_theme_color_override("font_color", C_GOLD)
	_lvl_hint = Label.new()
	_lvl_hint.add_theme_font_size_override("font_size", 13)
	_lvl_hint.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90))
	info.add_child(_lvl_title)
	info.add_child(_lvl_hint)
	top.add_child(info)

	var rst_b := _btn("↻", Color(0.28, 0.12, 0.16), C_RED, 22, 48)
	rst_b.custom_minimum_size = Vector2(56, 48)
	rst_b.pressed.connect(func(): _board.restart_level(true))
	top.add_child(rst_b)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 15)
	_stats_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	_game_screen.add_child(_stats_lbl)

	# Board
	_board = BoardViewScript.new()
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.level_cleared.connect(_on_level_cleared)
	_board.state_updated.connect(_on_state_updated)
	_game_screen.add_child(_board)

	# Action bar: WAIT / DASH
	var acts := HBoxContainer.new()
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("separation", 14)
	_game_screen.add_child(acts)

	var wait_b := _btn("WAIT TURN", Color(0.14, 0.20, 0.30), Color.WHITE, 16, 52)
	wait_b.custom_minimum_size = Vector2(180, 52)
	wait_b.pressed.connect(func(): _board.attempt_action(0, 0, true))
	acts.add_child(wait_b)

	_dash_btn = _btn("DASH (1)", Color(0.08, 0.28, 0.36), C_CYAN, 16, 52)
	_dash_btn.custom_minimum_size = Vector2(180, 52)
	_dash_btn.pressed.connect(func(): _board.toggle_dash())
	acts.add_child(_dash_btn)

	# Crisp D-Pad for mobile precision
	_dpad_box = GridContainer.new()
	_dpad_box.columns = 3
	_dpad_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dpad_box.add_theme_constant_override("h_separation", 8)
	_dpad_box.add_theme_constant_override("v_separation", 8)
	_game_screen.add_child(_dpad_box)

	var cells := [
		["", 0, 0], ["▲", 0, -1], ["", 0, 0],
		["◄", -1, 0], ["●", 0, 0], ["►", 1, 0],
		["", 0, 0], ["▼", 0, 1], ["", 0, 0],
	]
	for c in cells:
		if String(c[0]) == "":
			var sp := Control.new(); sp.custom_minimum_size = Vector2(72, 60)
			_dpad_box.add_child(sp)
		else:
			var label: String = String(c[0])
			var dx: int = int(c[1]); var dy: int = int(c[2])
			var db := _btn(label, Color(0.13, 0.17, 0.26), Color.WHITE, 22, 60)
			db.custom_minimum_size = Vector2(72, 60)
			db.pressed.connect(func(): _board.attempt_action(dx, dy, label == "●"))
			_dpad_box.add_child(db)

func _build_terms_modal() -> void:
	_terms_modal = _panel(Color(0.06, 0.08, 0.13, 0.98), C_GOLD, 2)
	_terms_modal.visible = false
	_terms_modal.set_anchors_preset(Control.PRESET_CENTER)
	_terms_modal.position = Vector2(-290, -260)
	_terms_modal.custom_minimum_size = Vector2(580, 520)
	add_child(_terms_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_terms_modal.add_child(vb)

	var h := Label.new()
	h.text = "$1,000 BOUNTY — RULES & TERMS"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", C_GOLD)
	vb.add_child(h)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 15)
	body.text = (
		"1. Eligibility: Open where permitted by law. No purchase necessary.\n\n"
		+ "2. Objective: Clear all 10 levels (01–10) without modifying the game or using automated solvers.\n\n"
		+ "3. Verification: Clearing Level 10 generates a unique SHA-256 Completion Proof Code (OWM-XXXX-XXXX-XXXX) tied to your turns, deaths, time, and move log.\n\n"
		+ "4. Prize Status: Contest organizer must confirm prize funding, active dates, and submission email before launching publicly. Void where prohibited."
	)
	vb.add_child(body)

	var close_b := _btn("CLOSE", C_GOLD, Color(0.05, 0.06, 0.08), 18, 52)
	close_b.pressed.connect(func(): _terms_modal.visible = false)
	vb.add_child(close_b)

func _build_claim_modal() -> void:
	_claim_modal = _panel(Color(0.06, 0.09, 0.14, 0.99), C_GOLD, 3)
	_claim_modal.visible = false
	_claim_modal.set_anchors_preset(Control.PRESET_CENTER)
	_claim_modal.position = Vector2(-290, -250)
	_claim_modal.custom_minimum_size = Vector2(580, 500)
	add_child(_claim_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	_claim_modal.add_child(vb)

	var h := Label.new()
	h.text = "🏆 VAULT BREACHED!\n$1,000 PROOF CODE"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 28)
	h.add_theme_color_override("font_color", C_GOLD)
	vb.add_child(h)

	_claim_text = Label.new()
	_claim_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_claim_text.add_theme_font_size_override("font_size", 18)
	_claim_text.add_theme_color_override("font_color", C_CYAN)
	vb.add_child(_claim_text)

	var copy_b := _btn("COPY PROOF CODE", C_CYAN, Color(0.04, 0.06, 0.10), 18, 54)
	copy_b.pressed.connect(func(): DisplayServer.clipboard_set(GameData.get_claim_summary()))
	vb.add_child(copy_b)

	var done_b := _btn("BACK TO MENU", C_GOLD, Color(0.05, 0.06, 0.08), 18, 52)
	done_b.pressed.connect(func(): _claim_modal.visible = false; _show_menu())
	vb.add_child(done_b)

func _show_menu() -> void:
	_playing = false
	_menu_screen.get_parent().visible = true
	_game_screen.get_parent().visible = false

func _start_level(idx: int) -> void:
	_level_idx = idx
	_playing = true
	_menu_screen.get_parent().visible = false
	_game_screen.get_parent().visible = true
	var cfg: Dictionary = LevelsScript.DATA[idx]
	_lvl_title.text = String(cfg["name"])
	_lvl_hint.text = String(cfg["hint"])
	_board.load_level(cfg, true)

func _on_state_updated(turns: int, keys_left: int, dashes_left: int, dash_armed: bool, deaths_here: int) -> void:
	_stats_lbl.text = "TURNS: %d   •   KEYS LEFT: %d   •   DEATHS: %d" % [turns, keys_left, deaths_here]
	_dash_btn.text = ("DASH ARMED!" if dash_armed else "DASH (%d)" % dashes_left)
	_dash_btn.disabled = dashes_left <= 0

func _on_level_cleared(turns: int, deaths_here: int, move_log: String) -> void:
	GameData.record_level_clear(_level_idx, turns, deaths_here, move_log)
	if _level_idx + 1 >= LevelsScript.DATA.size():
		GameData.mark_all_complete()
		_playing = false
		_open_claim()
	else:
		_start_level(_level_idx + 1)

func _open_claim() -> void:
	_claim_text.text = GameData.get_claim_summary()
	_claim_modal.visible = true

func _panel(bg: Color, border: Color, bw: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw; sb.border_width_right = bw
	sb.border_width_top = bw; sb.border_width_bottom = bw
	sb.corner_radius_top_left = 12; sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12; sb.corner_radius_bottom_right = 12
	sb.content_margin_left = 20; sb.content_margin_right = 20
	sb.content_margin_top = 16; sb.content_margin_bottom = 16
	p.add_theme_stylebox_override("panel", sb)
	return p

func _btn(txt: String, bg: Color, fg: Color, fsize: int, h: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, h)
	b.add_theme_font_size_override("font_size", fsize)
	b.add_theme_color_override("font_color", fg)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 10; sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10; sb.corner_radius_bottom_right = 10
	b.add_theme_stylebox_override("normal", sb)
	return b

