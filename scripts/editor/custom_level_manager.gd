extends Node

const SAVE_DIR := "user://custom_levels/"
const MAX_SLOTS := 5
const GRID_SIZE := 32

func _ready() -> void:
	ensure_directory()

func ensure_directory() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)

func get_slot_path(slot: int) -> String:
	return SAVE_DIR + "custom_level_%d.json" % slot

func save_custom_level(slot: int, data: Dictionary) -> bool:
	if slot < 1 or slot > MAX_SLOTS:
		push_error("CustomLevelManager: Noto'g'ri slot raqami: %d" % slot)
		return false
	ensure_directory()
	var file_path := get_slot_path(slot)
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_error("CustomLevelManager: Fayl ochib bo'lmadi: " + file_path)
		return false
	
	var json_string := JSON.stringify(data, "\t")
	file.store_string(json_string)
	file.close()
	return true

func load_custom_level(slot: int, cols: int = 30, floor_row: int = 12) -> Dictionary:
	if slot < 1 or slot > MAX_SLOTS:
		return get_default_level(cols, floor_row)
	var file_path := get_slot_path(slot)
	if not FileAccess.file_exists(file_path):
		return get_default_level(cols, floor_row)
		
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return get_default_level(cols, floor_row)
		
	var content := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	var err := json.parse(content)
	if err != OK or not (json.data is Dictionary):
		push_warning("CustomLevelManager: JSON o'qishda xatolik, standart daraja yuklanadi")
		return get_default_level(cols, floor_row)
		
	return json.data as Dictionary

func get_default_level(cols: int = 30, floor_row: int = 12) -> Dictionary:
	var safe_cols: int = maxi(10, cols)
	var safe_floor_row: int = maxi(4, floor_row)
	var default_elements: Array = []

	# Toza, tuzoqsiz boshlang'ich pol (chap devordan o'ng devorgacha — ZERO pre-placed traps)
	for gx in range(1, safe_cols - 1):
		default_elements.append({
			"type": "platform",
			"gx": gx,
			"gy": safe_floor_row,
			"x": gx * GRID_SIZE,
			"y": safe_floor_row * GRID_SIZE
		})

	var floor_y: int = safe_floor_row * GRID_SIZE
	var door_gx: int = clampi(safe_cols - 4, 3, safe_cols - 2)
	var spawn_gx: int = clampi(4, 1, maxi(1, door_gx - 2))

	return {
		"name": "Mening Zonam",
		"chapter": 1,
		"player_spawn": [spawn_gx * GRID_SIZE + 16, floor_y],
		"exit_door": [door_gx * GRID_SIZE + 16, floor_y],
		"elements": default_elements
	}
