extends Node2D

const SHAPES := ["circle", "square", "triangle"]
const COLORS := [Color.RED, Color.GREEN, Color.BLUE, Color.ORANGE, Color.PURPLE]
const SIZES := [0.6, 1.0, 1.4]
const TEX_SIZE := 128

const MAX_TRIALS := 5

var state := "MENU"
var current_big := 1
var current_options := 2

var trial_index := 0
var score := 0
var elapsed_time := 0.0
var locked := false
var correct_index := 0

var choices: Array = []
var choice_sprites: Array = []
var ref_sprite: Sprite2D
var tex_cache := {}

var ui_nodes: Array = []
var status_label: Label

func _ready() -> void:
	randomize()
	create_menu()

func _process(delta: float) -> void:
	if state == "PLAYING" and not locked:
		elapsed_time += delta

# --- CLEANUP HELPERS ---
func clear_ui() -> void:
	for node in ui_nodes:
		node.queue_free()
	ui_nodes.clear()

func clear_sprites() -> void:
	if ref_sprite:
		ref_sprite.queue_free()
		ref_sprite = null
	for s in choice_sprites:
		s.queue_free()
	choice_sprites.clear()
	choices.clear()

# --- MENU ---
func create_menu() -> void:
	state = "MENU"
	clear_ui()
	clear_sprites()

	var title = Label.new()
	title.text = "Select Test Level"
	title.position = Vector2(300, 50)
	title.add_theme_font_size_override("font_size", 32)
	add_child(title)
	ui_nodes.append(title)

	var level_configs = [
		{"big": 1, "opts": 2, "name": "Shapes (2 Options)"},
		{"big": 1, "opts": 3, "name": "Shapes (3 Options)"},
		{"big": 2, "opts": 2, "name": "Color (2 Options)"},
		{"big": 2, "opts": 3, "name": "Color (3 Options)"},
		{"big": 3, "opts": 2, "name": "Size (2 Options)"},
		{"big": 3, "opts": 3, "name": "Size (3 Options)"},
	]

	for i in range(level_configs.size()):
		var btn = Button.new()
		btn.text = level_configs[i]["name"]
		btn.position = Vector2(300, 120 + (i * 60))
		btn.size = Vector2(200, 40)
		btn.pressed.connect(start_test.bind(level_configs[i]["big"], level_configs[i]["opts"]))
		add_child(btn)
		ui_nodes.append(btn)

# --- TEST FLOW ---
func start_test(big: int, options: int) -> void:
	current_big = big
	current_options = options
	trial_index = 0
	score = 0
	elapsed_time = 0.0
	clear_ui()
	clear_sprites()
	start_trial()

func start_trial() -> void:
	state = "PLAYING"
	locked = false
	clear_ui()
	clear_sprites()

	status_label = Label.new()
	status_label.position = Vector2(20, 20)
	status_label.add_theme_font_size_override("font_size", 20)
	add_child(status_label)
	ui_nodes.append(status_label)

	var big_names = {1: "Shapes", 2: "Color", 3: "Size"}
	status_label.text = "%s (%d opts) - Trial %d/%d - Score: %d" % [
		big_names[current_big], current_options, trial_index + 1, MAX_TRIALS, score
	]

	var base_shape = SHAPES[randi() % SHAPES.size()]
	var base_color = COLORS[randi() % COLORS.size()]
	var ref = create_item(current_big, base_shape, base_color)
	correct_index = randi() % current_options

	for i in range(current_options):
		if i == correct_index:
			choices.append(ref)
		else:
			var d = create_item(current_big, base_shape, base_color)
			while same_item(d, ref, current_big):
				d = create_item(current_big, base_shape, base_color)
			choices.append(d)

	ref_sprite = make_sprite(ref, Vector2(400, 150))

	var xs = [280, 520] if current_options == 2 else [200, 400, 600]
	for i in range(choices.size()):
		choice_sprites.append(make_sprite(choices[i], Vector2(xs[i], 420)))

func handle_timeout() -> void:
	locked = true
	status_label.text = "Time's up!"
	await get_tree().create_timer(1.0).timeout
	next_trial()

func next_trial() -> void:
	trial_index += 1
	if trial_index >= MAX_TRIALS:
		show_results()
	else:
		start_trial()

# --- RESULTS ---
func get_stars(s: int, t: float) -> int:
	if s == 5 and t < 10.0: return 3
	if (s == 5 and t < 15.0) or (s == 4 and t < 12.0): return 2
	if s >= 3: return 1
	return 0

func show_results() -> void:
	state = "RESULTS"
	clear_ui()
	clear_sprites()

	var stars = get_stars(score, elapsed_time)
	var star_text = "★".repeat(stars) + "☆".repeat(3 - stars)

	var result_label = Label.new()
	result_label.text = "Test Complete!\nScore: %d / %d\nTotal Time: %.1f s\n%s" % [score, MAX_TRIALS, elapsed_time, star_text]
	result_label.position = Vector2(200, 120)
	result_label.size = Vector2(400, 160)
	result_label.add_theme_font_size_override("font_size", 32)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(result_label)
	ui_nodes.append(result_label)

	var goals_label = Label.new()
	goals_label.text = "Goals:\n★★★  5/5 in < 10s\n★★   5/5 in < 15s or 4/5 in < 12s\n★    3/5"
	goals_label.position = Vector2(200, 300)
	goals_label.size = Vector2(400, 120)
	goals_label.add_theme_font_size_override("font_size", 16)
	goals_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goals_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(goals_label)
	ui_nodes.append(goals_label)

	var btn = Button.new()
	btn.text = "Back to Menu"
	btn.position = Vector2(350, 440)
	btn.size = Vector2(100, 40)
	btn.pressed.connect(create_menu)
	add_child(btn)
	ui_nodes.append(btn)

# --- SHAPE LOGIC ---
func create_item(big: int, base_shape: String, base_color: Color) -> Dictionary:
	var shape = base_shape; var color = base_color; var size = 1.0
	if big == 1: shape = SHAPES[randi() % SHAPES.size()]; color = Color.BLACK
	elif big == 2: color = COLORS[randi() % COLORS.size()]
	elif big == 3: size = SIZES[randi() % SIZES.size()]
	return {"shape": shape, "color": color, "size": size}

func same_item(a, b, big: int) -> bool:
	if big == 1: return a["shape"] == b["shape"]
	elif big == 2: return a["shape"] == b["shape"] and a["color"] == b["color"]
	else: return a["shape"] == b["shape"] and a["color"] == b["color"] and a["size"] == b["size"]

func make_sprite(item: Dictionary, pos: Vector2) -> Sprite2D:
	var s = Sprite2D.new()
	s.texture = get_texture(item["shape"], item["color"])
	s.position = pos; s.scale = Vector2(item["size"], item["size"])
	add_child(s); return s

func get_texture(shape: String, color: Color) -> ImageTexture:
	var key = shape + color.to_html()
	if tex_cache.has(key): return tex_cache[key]

	# Godot 4: Image.create_empty() is the correct static method
	var img := Image.create_empty(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)

	img.fill(Color(0, 0, 0, 0))
	var c = TEX_SIZE / 2.0
	var r = TEX_SIZE / 2.0 - 8

	for x in range(TEX_SIZE):
		for y in range(TEX_SIZE):
			var inside := false
			if shape == "circle":
				inside = Vector2(x - c, y - c).length() <= r
			elif shape == "square":
				inside = abs(x - c) <= r and abs(y - c) <= r
			else:
				inside = in_tri(Vector2(x, y), Vector2(c, c - r), Vector2(c - r, c + r), Vector2(c + r, c + r))
			if inside:
				img.set_pixel(x, y, color)

	var tex = ImageTexture.create_from_image(img)
	tex_cache[key] = tex
	return tex

func in_tri(p, a, b, cc) -> bool:
	var d1 = (p.x - b.x) * (a.y - b.y) - (a.x - b.x) * (p.y - b.y)
	var d2 = (p.x - cc.x) * (b.y - cc.y) - (b.x - cc.x) * (p.y - cc.y)
	var d3 = (p.x - a.x) * (cc.y - a.y) - (cc.x - a.x) * (p.y - a.y)
	return not ((d1 < 0 or d2 < 0 or d3 < 0) and (d1 > 0 or d2 > 0 or d3 > 0))

func point_in_shape(shape: String, local_pos: Vector2, scale: float) -> bool:
	var c = TEX_SIZE / 2.0; var r = (TEX_SIZE / 2.0 - 8) * scale
	var p = local_pos / scale + Vector2(c, c)
	if shape == "circle": return p.distance_to(Vector2(c, c)) <= r
	elif shape == "square": return abs(p.x - c) <= r and abs(p.y - c) <= r
	else: return in_tri(p, Vector2(c, c - r), Vector2(c - r, c + r), Vector2(c + r, c + r))

# --- INPUT ---
func _input(event: InputEvent) -> void:
	if state != "PLAYING" or locked: return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in range(choice_sprites.size()):
			var local_pos = event.position - choice_sprites[i].position
			if point_in_shape(choices[i]["shape"], local_pos, choices[i]["size"]):
				locked = true
				if i == correct_index:
					score += 1
					status_label.text = "Correct!"
				else:
					status_label.text = "Wrong!"
				await get_tree().create_timer(0.5).timeout
				next_trial()
				return
