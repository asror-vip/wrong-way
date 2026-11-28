extends SceneTree

var _started := false
var _checks: int = 0
var _failures: Array[String] = []

func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		call_deferred("_run_all")
	return false

func _expect(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		print("[FAIL] " + msg)
	else:
		print("[PASS] " + msg)

func _backup_custom_slots() -> Dictionary:
	var backup := {}
	var clm := root.get_node_or_null("/root/CustomLevelManager")
	if clm:
		for i in range(1, 6):
			var p: String = clm.get_slot_path(i)
			if FileAccess.file_exists(p):
				var f := FileAccess.open(p, FileAccess.READ)
				if f:
					backup[p] = f.get_buffer(f.get_length())
					f.close()
	return backup

func _restore_custom_slots(backup: Dictionary) -> void:
	var clm := root.get_node_or_null("/root/CustomLevelManager")
	if clm:
		for i in range(1, 6):
			var p: String = clm.get_slot_path(i)
			if backup.has(p):
				var f := FileAccess.open(p, FileAccess.WRITE)
				if f:
					f.store_buffer(backup[p])
					f.close()
			elif FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _run_all() -> void:
	var slot_backup := _backup_custom_slots()
	print("=== Starting Level Editor P0+P1 & Playtest Verification ===")

	await _test_editor_layout_and_palette()
	await _test_multi_cell_bounds_and_reload_slot()
	await _test_physics_trap_placement_rules_and_orphan_cleanup()
	await _test_platform_merge_and_wall_flags()
	await _test_trap_spawning_and_spring_physics()
	await _test_playtest_lifecycle_ad_guard_and_touch_controls()
	await _test_v130_wysiwyg_biomes_and_dynamic_viewport()

	_restore_custom_slots(slot_backup)

	print("\n=== SUMMARY: %d checks, %d failures ===" % [_checks, _failures.size()])
	if _failures.is_empty():
		print("ALL LEVEL EDITOR P0+P1 CHECKS PASSED!")
		quit(0)
	else:
		for f in _failures:
			print("  FAILURE: " + f)
		quit(1)

func _instantiate_editor() -> Control:
	root.size = Vector2i(960, 540)
	var scn := load("res://scenes/editor/level_editor.tscn") as PackedScene
	_expect(scn != null, "level_editor.tscn loads cleanly")
	var ed := scn.instantiate() as Control
	root.add_child(ed)
	return ed

func _test_editor_layout_and_palette() -> void:
	var ed := _instantiate_editor()
	await process_frame
	await process_frame

	# AtmosphericBackdrop/BgTexture uses stretch_mode = 6 (STRETCH_KEEP_ASPECT_COVERED) for 20:9 phones
	var bg := ed.get_node_or_null("AtmosphericBackdrop/BgTexture") as TextureRect
	_expect(bg != null and bg.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "AtmosphericBackdrop/BgTexture uses stretch_mode=6 (KEEP_ASPECT_COVERED)")

	# Initial hover_cell must not highlight (0,0) under TopBar
	_expect(ed.hover_cell == Vector2i(-1, -1), "Initial hover_cell is Vector2i(-1, -1)")

	# Bottom editable row must not overlap BottomPalette
	var grid_bottom_y: float = float((ed.MAX_ROW + 1) * ed.GRID_SIZE)
	var palette_top_y: float = ed.bottom_palette.position.y
	_expect(grid_bottom_y <= palette_top_y, "Editable grid bottom (%.0f) does not overlap BottomPalette top (%.0f)" % [grid_bottom_y, palette_top_y])

	# Tool cards use MOUSE_FILTER_PASS and clipped labels
	var all_cards_pass := true
	var all_labels_clip := true
	for id in ed.tool_cards:
		var btn: Button = ed.tool_cards[id]["btn"]
		var lbl: Label = ed.tool_cards[id]["lbl"]
		if btn.mouse_filter != Control.MOUSE_FILTER_PASS:
			all_cards_pass = false
		if not lbl.clip_text:
			all_labels_clip = false
	_expect(all_cards_pass and ed.tool_cards.size() >= 10, "All BottomPalette tool cards use MOUSE_FILTER_PASS")
	_expect(all_labels_clip, "All BottomPalette tool card labels enable clip_text")

	# Real Viewport touch drag starting directly on a tool card scrolls horizontally and suppresses accidental tool switch
	ed.current_tool = "platform"
	var spikes_btn: Button = ed.tool_cards["spikes"]["btn"]
	var spikes_center: Vector2 = spikes_btn.get_global_rect().get_center()
	var st_down := InputEventScreenTouch.new()
	st_down.index = 0
	st_down.pressed = true
	st_down.position = spikes_center
	root.push_input(st_down)
	var st_drag := InputEventScreenDrag.new()
	st_drag.index = 0
	st_drag.position = spikes_center + Vector2(-120, 0)
	st_drag.relative = Vector2(-120, 0)
	root.push_input(st_drag)
	var st_up := InputEventScreenTouch.new()
	st_up.index = 0
	st_up.pressed = false
	st_up.position = spikes_center + Vector2(-120, 0)
	root.push_input(st_up)
	_expect(ed.palette_scroll.scroll_horizontal > 0, "BottomPalette real Viewport touch drag scrolls horizontally (scroll_horizontal=%d)" % ed.palette_scroll.scroll_horizontal)
	_expect(ed._palette_drag_moved, "BottomPalette drag sets _palette_drag_moved to block same-frame accidental tool tap")

	# Simulate button pressed right after drag (same frame) -> should NOT switch tool
	var erase_btn: Button = ed.tool_cards["erase"]["btn"]
	erase_btn.pressed.emit()
	_expect(ed.current_tool == "platform", "Dragging BottomPalette does not accidentally switch current_tool")

	# Next frame, deferred flag clears so a subsequent click selects tool normally
	await process_frame
	_expect(not ed._palette_drag_moved, "BottomPalette _palette_drag_moved resets on next frame")
	erase_btn.pressed.emit()
	_expect(ed.current_tool == "erase", "Subsequent tap after drag selects tool cleanly")

	ed.queue_free()
	await process_frame

func _test_multi_cell_bounds_and_reload_slot() -> void:
	var clm := root.get_node_or_null("/root/CustomLevelManager")
	var empty_slot := 5
	var empty_path: String = clm.get_slot_path(empty_slot)
	if FileAccess.file_exists(empty_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(empty_path))

	var ed := _instantiate_editor()
	await process_frame

	# Switch to empty slot 5
	ed.current_slot = empty_slot
	ed._load_slot(empty_slot)
	_expect(ed.is_save_mode == true, "Empty slot loads in Save mode")

	# Trigger Reload (ID 99) on empty slot -> must STAY in Save mode!
	var reload_idx := -1
	for i in range(ed.slot_btn.item_count):
		if ed.slot_btn.get_item_id(i) == 99:
			reload_idx = i
			break
	_expect(reload_idx != -1, "Slot dropdown contains Reload (ID 99)")
	ed._on_slot_selected(reload_idx)
	_expect(ed.is_save_mode == true, "Reload (ID 99) on empty slot keeps is_save_mode == true")

	# Save slot 5 -> switches to Load mode; Reload keeps Load mode
	ed._on_save_pressed()
	_expect(FileAccess.file_exists(empty_path) and not ed.is_save_mode, "Saving slot switches button to Load mode")
	ed._on_slot_selected(reload_idx)
	_expect(not ed.is_save_mode, "Reload (ID 99) on saved slot keeps is_save_mode == false")

	# Multi-cell placement bounds (with valid solid platform support under floor-dependent tools)
	var cols: int = ed._get_cols()
	var min_r: int = ed._get_min_row()
	var floor_r: int = ed._get_default_floor_row()
	# Add supporting platforms at row 4 (gx=1) so door/fake_door at (1, 3) have floor support
	ed.cell_map["1_4"] = {"type": "platform", "gx": 1, "gy": 4, "x": 32, "y": 4 * 32}

	ed.current_tool = "door"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(4, 2 * 32 + 4)) # gx=0, gy=2 -> clamped to gx=1, gy=3 (standing on 1_4)
	_expect(ed.exit_door_pos.x == float(1 * 32 + 16), "Exit door gx=0 clamped to gx=1 (x=%.0f)" % ed.exit_door_pos.x)
	_expect(ed.exit_door_pos.y == float(3 * 32 + 32), "Exit door gy=2 clamped to gy>=3 (y=%.0f)" % ed.exit_door_pos.y)

	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(float((cols - 1) * 32 + 4), float((floor_r - 1) * 32 + 4))) # gx=cols-1 -> clamped to cols-2 on default floor
	_expect(ed.exit_door_pos.x == float((cols - 2) * 32 + 16), "Exit door gx=cols-1 clamped to cols-2")

	ed.current_tool = "player"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(4, float((floor_r - 1) * 32 + 4))) # gx=0 -> clamped to 1 on default floor
	_expect(ed.player_spawn.x == float(1 * 32 + 16), "Player spawn gx=0 clamped to gx=1")
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(float((cols - 1) * 32 + 4), float((floor_r - 1) * 32 + 4))) # gx=cols-1 -> clamped to cols-2
	_expect(ed.player_spawn.x == float((cols - 2) * 32 + 16), "Player spawn gx=cols-1 clamped to cols-2")

	ed.current_tool = "fake_door"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(4, 2 * 32 + 4))
	_expect(ed.cell_map.has("1_3") and not ed.cell_map.has("0_2"), "Fake door at (0,2) clamped to (1,3)")

	ed.current_tool = "crusher"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(float((cols - 1) * 32 + 4), float(ed.MAX_ROW * 32 + 4)))
	var expected_crusher_key := "%d_%d" % [cols - 3, min_r]
	_expect(ed.cell_map.has(expected_crusher_key), "Crusher at bottom-right corner snaps to ceiling %s" % expected_crusher_key)

	# Multi-cell erase: tapping non-anchor cells of crusher (2x2) and fake_door (1x2) removes them cleanly
	ed.current_tool = "erase"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(float((cols - 2) * 32 + 4), float((min_r + 1) * 32 + 4))) # bottom-right cell of 2x2 ceiling crusher
	_expect(not ed.cell_map.has(expected_crusher_key), "Eraser on bottom-right cell of 2x2 crusher removes crusher anchor %s" % expected_crusher_key)
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(float(1 * 32 + 4), float(2 * 32 + 4))) # top cell (1,2) of 1x2 fake_door anchored at (1,3)
	_expect(not ed.cell_map.has("1_3"), "Eraser on top cell of 1x2 fake_door removes fake_door anchor 1_3")

	# CustomLevelManager bounds check on load & save
	_expect(not clm.save_custom_level(0, {}) and not clm.save_custom_level(99, {}), "CustomLevelManager.save_custom_level rejects out-of-range slots")
	_expect(clm.load_custom_level(0).has("elements") and clm.load_custom_level(99).has("elements"), "CustomLevelManager.load_custom_level safely falls back for out-of-range slots")

	ed.queue_free()
	await process_frame

func _test_physics_trap_placement_rules_and_orphan_cleanup() -> void:
	var ed := _instantiate_editor()
	await process_frame

	var min_r: int = ed._get_min_row()
	var floor_r: int = ed._get_default_floor_row()
	ed.cell_map.clear()
	for gx in range(1, ed._get_cols() - 1):
		ed.cell_map["%d_%d" % [gx, floor_r]] = {"type": "platform", "gx": gx, "gy": floor_r, "x": gx * 32, "y": floor_r * 32}
	# Add an elevated mid-air platform at (10, 6)
	ed.cell_map["10_6"] = {"type": "platform", "gx": 10, "gy": 6, "x": 10 * 32, "y": 6 * 32}
	ed.player_spawn = Vector2(3 * 32 + 16, floor_r * 32)
	ed.exit_door_pos = Vector2(20 * 32 + 16, floor_r * 32)

	# 1. pop_up_spikes: invalid mid-air, valid on top of platform, auto-snaps when tapping floor platform directly
	_expect(not ed._is_cell_valid_for_tool(Vector2i(5, 7), "pop_up_spikes"), "pop_up_spikes rejects mid-air cell (5,7)")
	ed.current_tool = "pop_up_spikes"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(5 * 32 + 8, 7 * 32 + 8))
	_expect(not ed.cell_map.has("5_7"), "pop_up_spikes tap in mid-air does not place")
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(6 * 32 + 8, floor_r * 32 + 8)) # tap directly ON floor platform (6, floor_r)
	_expect(
		ed.cell_map.has("6_%d" % (floor_r - 1)) and str(ed.cell_map["6_%d" % (floor_r - 1)].get("type", "")) == "pop_up_spikes"
		and str(ed.cell_map["6_%d" % floor_r].get("type", "")) == "platform",
		"pop_up_spikes tapping floor platform auto-snaps onto (6, floor_r-1) without overwriting floor"
	)

	# 2. spikes & spring: only valid directly on top of solid platform
	_expect(not ed._is_cell_valid_for_tool(Vector2i(7, 7), "spikes"), "spikes rejects mid-air cell")
	_expect(ed._is_cell_valid_for_tool(Vector2i(7, floor_r - 1), "spikes"), "spikes accepts cell directly on solid floor")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(7, 7), "spring"), "spring rejects mid-air cell")
	_expect(ed._is_cell_valid_for_tool(Vector2i(7, floor_r - 1), "spring"), "spring accepts cell directly on solid floor")

	# 3. fake_door, door, player: only valid standing on solid platform (and door/fake_door need clear cell above)
	_expect(not ed._is_cell_valid_for_tool(Vector2i(8, 7), "player"), "player rejects mid-air cell")
	_expect(ed._is_cell_valid_for_tool(Vector2i(8, floor_r - 1), "player"), "player accepts cell on solid floor")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(8, 7), "door"), "door rejects mid-air cell")
	_expect(ed._is_cell_valid_for_tool(Vector2i(8, floor_r - 1), "door"), "door accepts cell on solid floor with clear headroom")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(8, 7), "fake_door"), "fake_door rejects mid-air cell")
	# Place ceiling blocker at (10, 4) -> fake_door/door at (10, 5) has platform below (10, 6) but blocked above at (10, 4)
	ed.cell_map["10_4"] = {"type": "platform", "gx": 10, "gy": 4, "x": 10 * 32, "y": 4 * 32}
	_expect(not ed._is_cell_valid_for_tool(Vector2i(10, 5), "fake_door"), "fake_door rejects cell when (gx, gy-1) is blocked by platform")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(10, 5), "door"), "door rejects cell when (gx, gy-1) is blocked by platform")

	# 4. crusher: only valid attached to ceiling (gy == min_r), snaps to ceiling on tap
	_expect(not ed._is_cell_valid_for_tool(Vector2i(12, min_r + 3), "crusher"), "crusher rejects mid-air row")
	_expect(ed._is_cell_valid_for_tool(Vector2i(12, min_r), "crusher"), "crusher accepts ceiling row")
	ed.current_tool = "crusher"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(12 * 32 + 8, (min_r + 5) * 32 + 8))
	_expect(ed.cell_map.has("12_%d" % min_r) and not ed.cell_map.has("12_%d" % (min_r + 5)), "crusher auto-snaps to ceiling row when placed")

	# 5. falling (stalactite): valid on ceiling OR directly under solid platform, invalid mid-air
	_expect(ed._is_cell_valid_for_tool(Vector2i(15, min_r), "falling"), "falling accepts ceiling row")
	_expect(ed._is_cell_valid_for_tool(Vector2i(10, 7), "falling"), "falling accepts cell directly underneath solid platform (10,6)")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(15, 7), "falling"), "falling rejects floating mid-air cell")

	# 6. saw & circular_saw: valid in interior air, invalid on solid platform
	_expect(ed._is_cell_valid_for_tool(Vector2i(15, 8), "saw"), "saw accepts interior air")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(10, 6), "saw"), "saw rejects solid platform overlap")
	_expect(ed._is_cell_valid_for_tool(Vector2i(16, 8), "circular_saw"), "circular_saw accepts interior air")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(10, 6), "circular_saw"), "circular_saw rejects solid platform overlap")

	# 7. Erase platform cleans up orphaned traps above & falling spike below, and protects player/door support
	ed.cell_map["10_5"] = {"type": "spikes", "gx": 10, "gy": 5, "x": 10 * 32, "y": 5 * 32}
	ed.cell_map["10_7"] = {"type": "falling", "gx": 10, "gy": 7, "x": 10 * 32, "y": 7 * 32}
	ed.current_tool = "erase"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(10 * 32 + 8, 6 * 32 + 8))
	_expect(not ed.cell_map.has("10_6") and not ed.cell_map.has("10_5") and not ed.cell_map.has("10_7"), "Erasing platform (10,6) automatically cleans up orphaned spikes (10,5) and falling spike (10,7)")

	# Protected support platforms under player_spawn (3, floor_r) and exit_door_pos (20, floor_r) cannot be erased
	_expect(not ed._is_cell_valid_for_tool(Vector2i(3, floor_r), "erase"), "Erase marks platform under player_spawn as invalid/protected")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(20, floor_r), "erase"), "Erase marks platform under exit_door_pos as invalid/protected")
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(3 * 32 + 8, floor_r * 32 + 8))
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(20 * 32 + 8, floor_r * 32 + 8))
	_expect(ed.cell_map.has("3_%d" % floor_r) and ed.cell_map.has("20_%d" % floor_r), "Protected support platforms under player_spawn and exit_door_pos cannot be erased")

	# 8. trap_floor & platform cannot overwrite protected support platforms, player/door cells, or leave orphaned traps/overlapping crushers
	_expect(not ed._is_cell_valid_for_tool(Vector2i(3, floor_r), "trap_floor"), "trap_floor rejects protected platform under player_spawn")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(20, floor_r), "trap_floor"), "trap_floor rejects protected platform under exit_door_pos")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(3, floor_r - 1), "platform"), "platform rejects player_spawn occupied cell")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(20, floor_r - 1), "platform"), "platform rejects exit_door bottom cell")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(20, floor_r - 2), "platform"), "platform rejects exit_door top headroom cell")
	_expect(not ed._is_cell_valid_for_tool(Vector2i(3, floor_r - 1), "trap_floor"), "trap_floor rejects player_spawn occupied cell")

	# Replacing a normal platform with trap_floor cleans up orphaned traps above & falling spike below
	ed.cell_map["11_6"] = {"type": "platform", "gx": 11, "gy": 6, "x": 11 * 32, "y": 6 * 32}
	ed.cell_map["11_5"] = {"type": "spikes", "gx": 11, "gy": 5, "x": 11 * 32, "y": 5 * 32}
	ed.cell_map["11_7"] = {"type": "falling", "gx": 11, "gy": 7, "x": 11 * 32, "y": 7 * 32}
	ed.current_tool = "trap_floor"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(11 * 32 + 8, 6 * 32 + 8))
	_expect(
		str(ed.cell_map.get("11_6", {}).get("type", "")) == "trap_floor"
		and not ed.cell_map.has("11_5") and not ed.cell_map.has("11_7"),
		"Replacing platform (11,6) with trap_floor cleans up orphaned spikes (11,5) and falling spike (11,7)"
	)

	# Placing platform onto secondary cell of 2x2 crusher removes overlapped crusher anchor cleanly
	_expect(ed.cell_map.has("12_%d" % min_r), "Crusher anchor exists at (12, min_r) before overlap test")
	ed.current_tool = "platform"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(13 * 32 + 8, (min_r + 1) * 32 + 8))
	_expect(
		not ed.cell_map.has("12_%d" % min_r) and str(ed.cell_map.get("13_%d" % (min_r + 1), {}).get("type", "")) == "platform",
		"Placing platform on crusher secondary cell cleans up overlapped crusher anchor"
	)

	ed.queue_free()
	await process_frame

func _test_platform_merge_and_wall_flags() -> void:
	var ed := _instantiate_editor()
	await process_frame

	ed.cell_map.clear()
	# Paint horizontal floor RIGHT-TO-LEFT: (8,12), (7,12), (6,12)
	for gx in [8, 7, 6]:
		ed.cell_map["%d_12" % gx] = {"type": "platform", "gx": gx, "gy": 12, "x": gx * 32, "y": 12 * 32}
	# Add vertical stack: (6,11) directly above (6,12) -> (6,12) has_above=true, (7..8,12) has_above=false
	ed.cell_map["6_11"] = {"type": "platform", "gx": 6, "gy": 11, "x": 6 * 32, "y": 11 * 32}

	ed._on_test_pressed()
	await process_frame

	var user_plats: Array = []
	var left_w: Node = null
	var right_w: Node = null
	for c in ed.playtest_world.get_children():
		if c is SolidPlatform:
			if c.name == "LeftWall":
				left_w = c
			elif c.name == "RightWall":
				right_w = c
			elif c.name != "Ceiling":
				user_plats.append(c)

	_expect(left_w != null and left_w.is_extension_or_wall == true, "Auto LeftWall sets is_extension_or_wall=true")
	_expect(right_w != null and right_w.is_extension_or_wall == true, "Auto RightWall sets is_extension_or_wall=true")
	# Expect exactly 3 user platforms: (6,11)[w=32,wall=false], (6,12)[w=32,wall=true], (7..8,12)[w=64,wall=false]
	_expect(user_plats.size() == 3, "Right-to-left platform merge produces zero duplicates & splits vertical stack cleanly (count=%d)" % user_plats.size())
	var found_top_6_11 := false
	var found_under_6_12 := false
	var found_merged_7_8 := false
	for p in user_plats:
		if p.position == Vector2(6 * 32, 11 * 32) and p.platform_size == Vector2(32, 32) and not p.is_extension_or_wall:
			found_top_6_11 = true
		elif p.position == Vector2(6 * 32, 12 * 32) and p.platform_size == Vector2(32, 32) and p.is_extension_or_wall:
			found_under_6_12 = true
		elif p.position == Vector2(7 * 32, 12 * 32) and p.platform_size == Vector2(64, 32) and not p.is_extension_or_wall:
			found_merged_7_8 = true
	_expect(found_top_6_11 and found_under_6_12 and found_merged_7_8, "Merged horizontal span (64px) and vertical stack is_extension_or_wall flags match")

	ed._on_stop_test_pressed()
	_expect(ed.playtest_world.get_child_count() == 0, "_clear_test_world removes children immediately via remove_child before queue_free")

	ed.queue_free()
	await process_frame

func _test_trap_spawning_and_spring_physics() -> void:
	var ed := _instantiate_editor()
	await process_frame

	ed.cell_map.clear()
	# Solid floor across row 12 (gx 2..20)
	for gx in range(2, 21):
		ed.cell_map["%d_12" % gx] = {"type": "platform", "gx": gx, "gy": 12, "x": gx * 32, "y": 12 * 32}

	# Place spring via tool to verify positive bounce_force stored
	ed.current_tool = "spring"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(6 * 32 + 8, 11 * 32 + 8))
	_expect(float(ed.cell_map["6_11"].get("bounce_force", 0.0)) > 0.0, "Spring tool stores positive bounce_force")

	# Place crusher at (10, 2) above row-12 floor -> target_y should be 384 - 64 = 320
	ed.cell_map["10_2"] = {"type": "crusher", "gx": 10, "gy": 2, "x": 10 * 32, "y": 2 * 32}
	# Place crusher over open pit at (23, 2) -> target_y reaches bottom of arena
	ed.cell_map["23_2"] = {"type": "crusher", "gx": 23, "gy": 2, "x": 23 * 32, "y": 2 * 32}
	# Place saw, circular_saw, pop_up_spikes, falling, trap_floor (lower row gy=12)
	ed.cell_map["14_9"] = {"type": "saw", "gx": 14, "gy": 9, "x": 14 * 32, "y": 9 * 32, "move_distance": 64.0, "radius": 18.0}
	ed.cell_map["17_8"] = {"type": "circular_saw", "gx": 17, "gy": 8, "x": 17 * 32, "y": 8 * 32, "orbit_radius": 64.0, "saw_radius": 22.0}
	ed.cell_map["8_11"] = {"type": "pop_up_spikes", "gx": 8, "gy": 11, "x": 8 * 32, "y": 11 * 32}
	ed.cell_map["12_3"] = {"type": "falling", "gx": 12, "gy": 3, "x": 12 * 32, "y": 3 * 32, "trigger_distance": 360.0}
	ed.cell_map["21_12"] = {"type": "trap_floor", "gx": 21, "gy": 12, "x": 21 * 32, "y": 12 * 32}
	ed.cell_map["21_8"] = {"type": "trap_floor", "gx": 21, "gy": 8, "x": 21 * 32, "y": 8 * 32}

	# Spawn player right next to/on spring at (6, 11) -> feet at (6*32+16, 12*32 = 384)
	ed.player_spawn = Vector2(6 * 32 + 16, 12 * 32)
	ed.exit_door_pos = Vector2(18 * 32 + 16, 12 * 32)

	ed._on_test_pressed()
	await physics_frame
	await physics_frame

	var spring_node: SpringTrap = null
	var floor_crusher: Crusher = null
	var pit_crusher: Crusher = null
	var saw_node: MovingSawTrap = null
	var csaw_node: CircularSawTrap = null
	var popup_node: PopUpSpikesTrap = null
	var falling_node: FallingSpikeTrap = null
	var trap_floor_node: TrapFloor = null
	var elevated_trap_floor_node: TrapFloor = null
	var player_node: PlayerController = null

	for c in ed.playtest_world.get_children():
		if c is SpringTrap: spring_node = c
		elif c is Crusher:
			if is_equal_approx(c.initial_position.x, 10.0 * 32.0):
				floor_crusher = c
			else:
				pit_crusher = c
		elif c is MovingSawTrap: saw_node = c
		elif c is CircularSawTrap: csaw_node = c
		elif c is PopUpSpikesTrap: popup_node = c
		elif c is FallingSpikeTrap: falling_node = c
		elif c is TrapFloor:
			if is_equal_approx(c.position.y, 12.0 * 32.0):
				trap_floor_node = c
			else:
				elevated_trap_floor_node = c
		elif c is PlayerController: player_node = c

	_expect(spring_node != null and spring_node.position == Vector2(6 * 32, 12 * 32), "Spring spawns anchored at y + GRID_SIZE (pos=%s)" % str(spring_node.position if spring_node else Vector2.ZERO))
	_expect(spring_node != null and spring_node.visible_when_idle == true and spring_node.bounce_force > 0.0, "Spring sets visible_when_idle=true and positive bounce_force")
	_expect(player_node != null and player_node.velocity.y < -500.0, "Spring launches player upward in editor playtest (vy=%.1f)" % (player_node.velocity.y if player_node else 0.0))

	_expect(floor_crusher != null and is_equal_approx(floor_crusher.target_y, 320.0), "Crusher above row-12 floor reaches target_y=320.0 (got %.1f)" % (floor_crusher.target_y if floor_crusher else -1.0))
	var expected_pit_y: float = float((ed.MAX_ROW + 1) * ed.GRID_SIZE) - 64.0
	_expect(pit_crusher != null and is_equal_approx(pit_crusher.target_y, expected_pit_y), "Crusher over open pit reaches arena bottom %.1f (got %.1f)" % [expected_pit_y, pit_crusher.target_y if pit_crusher else -1.0])

	_expect(saw_node != null and is_equal_approx(saw_node.radius, 18.0) and is_equal_approx(saw_node.patrol_distance, 64.0), "MovingSawTrap receives radius & patrol_distance properly")
	_expect(csaw_node != null and is_equal_approx(csaw_node.saw_radius, 22.0), "CircularSawTrap receives saw_radius properly")
	_expect(popup_node != null and is_equal_approx(popup_node.max_spike_height, 32.0) and is_equal_approx(popup_node.position.y, 12.0 * 32.0), "PopUpSpikesTrap receives max_spike_height=32 and floor-aligned y")
	_expect(falling_node != null and is_equal_approx(falling_node.trigger_distance, 360.0), "FallingSpikeTrap receives trigger_distance properly")
	_expect(
		trap_floor_node != null
		and trap_floor_node.auto_extend_to_bottom
		and trap_floor_node.position.y + trap_floor_node.platform_size.y >= ed._get_canvas_height(),
		"TrapFloor on base floor row extends seamlessly to canvas bottom with zero gap (end_y=%.1f)" % ((trap_floor_node.position.y + trap_floor_node.platform_size.y) if trap_floor_node else -1.0)
	)
	_expect(
		elevated_trap_floor_node != null
		and not elevated_trap_floor_node.auto_extend_to_bottom
		and elevated_trap_floor_node.platform_size == Vector2(32, 32),
		"Elevated mid-air TrapFloor stays 32x32 without pillar stretching (size=%s)" % str(elevated_trap_floor_node.platform_size if elevated_trap_floor_node else Vector2.ZERO)
	)

	# Verify trap reset fires cleanly on GameManager.player_respawned
	if trap_floor_node:
		trap_floor_node.is_triggered = true
		var gm := root.get_node_or_null("/root/GameManager")
		gm.player_respawned.emit()
		_expect(not trap_floor_node.is_triggered, "TrapFloor resets cleanly on GameManager.player_respawned")

	# Live runtime physics: MovingSaw patrols c -> c + (64, 0), Crusher triggers & slams to target_y=320, PopUpSpikes erupts
	if saw_node and floor_crusher and popup_node and player_node:
		var saw_start_x: float = saw_node.start_pos.x
		var saw_max_x: float = saw_node.global_position.x
		player_node.is_invulnerable = false
		player_node.invulnerable_timer = 0.0
		player_node.global_position = Vector2(10.0 * 32.0 + 32.0, 12.0 * 32.0) # under floor_crusher
		var crusher_slammed := false
		for _i in range(40):
			await physics_frame
			saw_max_x = maxf(saw_max_x, saw_node.global_position.x)
			if is_equal_approx(floor_crusher.global_position.y, 320.0):
				crusher_slammed = true
		_expect(saw_max_x >= saw_start_x + 60.0 and saw_max_x <= saw_start_x + 65.0, "MovingSawTrap patrols from start_x to start_x + 64 (max_dx=%.1f)" % (saw_max_x - saw_start_x))
		_expect(crusher_slammed, "Crusher live-triggers and slams down to target_y=320.0 in playtest (y=%.1f)" % floor_crusher.global_position.y)

	ed._on_stop_test_pressed()
	ed.queue_free()
	await process_frame

func _test_playtest_lifecycle_ad_guard_and_touch_controls() -> void:
	var gm := root.get_node_or_null("/root/GameManager")
	var sm := root.get_node_or_null("/root/SaveManager")
	var snd := root.get_node_or_null("/root/SoundManager")
	var loc := root.get_node_or_null("/root/LocaleManager")

	var ed := _instantiate_editor()
	await process_frame

	# 1. Verify 10th-death interstitial ad does NOT trigger in editor mode
	gm.level_deaths = 10
	ed._on_test_pressed()
	await process_frame
	_expect(gm.is_custom_editor_mode == true and snd.is_gameplay_mode == true, "Playtest enables is_custom_editor_mode and SoundManager gameplay mode")
	var player_node := get_first_node_in_group("player") as PlayerController
	_expect(player_node != null, "Playtest spawns PlayerController")
	paused = false
	player_node.respawn()
	_expect(not paused, "10th-death interstitial ad is suppressed in editor mode (tree not paused)")

	# 2. Verify PlaytestUI Touch Controls: Dash button, localization, PC hidden, custom layout/scale, multi-touch + D-pad slide
	_expect(ed.dash_btn != null and ed.jump_btn != null and ed.left_btn != null and ed.right_btn != null, "PlaytestUI has Left, Right, Dash, and Jump touch buttons")
	_expect(not ed.touch_controls.visible, "PlaytestUI TouchControls hidden on desktop PC")

	var prev_lang: String = loc.current_language
	loc.set_language("en")
	_expect(ed.jump_btn.text == "JUMP" and ed.dash_btn.text == "DASH", "PlaytestUI Jump/Dash localized in EN")
	loc.set_language("ru")
	_expect(ed.jump_btn.text == "ПРЫЖОК" and ed.dash_btn.text == "РЫВОК", "PlaytestUI Jump/Dash localized in RU")
	loc.set_language(prev_lang)

	# Custom touch layout & scale
	var prev_scale: float = sm.touch_button_scale
	var prev_layout: Dictionary = sm.custom_touch_layout.duplicate(true)
	sm.touch_button_scale = 1.2
	sm.custom_touch_layout = {"dash": [650.0, 400.0], "jump": [800.0, 400.0]}
	ed._apply_playtest_touch_layout()
	_expect(ed.dash_btn.position == Vector2(650.0, 400.0) and is_equal_approx(ed.dash_btn.size.x, 78.0 * 1.2), "PlaytestUI applies SaveManager custom_touch_layout and touch_button_scale")
	sm.touch_button_scale = prev_scale
	sm.custom_touch_layout = prev_layout
	ed._apply_playtest_touch_layout()

	# Simulate mobile multi-touch + D-pad thumb-slide
	ed.touch_controls.visible = true
	var left_center: Vector2 = ed.left_btn.position + ed.left_btn.size * 0.5
	var right_center: Vector2 = ed.right_btn.position + ed.right_btn.size * 0.5
	var dash_center: Vector2 = ed.dash_btn.position + ed.dash_btn.size * 0.5
	var jump_center: Vector2 = ed.jump_btn.position + ed.jump_btn.size * 0.5

	var t_left := InputEventScreenTouch.new()
	t_left.index = 0
	t_left.pressed = true
	t_left.position = left_center
	ed._input(t_left)

	var t_dash := InputEventScreenTouch.new()
	t_dash.index = 1
	t_dash.pressed = true
	t_dash.position = dash_center
	ed._input(t_dash)

	var t_jump := InputEventScreenTouch.new()
	t_jump.index = 2
	t_jump.pressed = true
	t_jump.position = jump_center
	ed._input(t_jump)

	_expect(Input.is_action_pressed("move_left") and Input.is_action_pressed("dash") and Input.is_action_pressed("jump"), "Multi-touch activates move_left + dash + jump simultaneously")

	# Thumb-slide finger 0 from LeftBtn -> RightBtn
	var d_slide := InputEventScreenDrag.new()
	d_slide.index = 0
	d_slide.position = right_center
	ed._input(d_slide)
	_expect(not Input.is_action_pressed("move_left") and Input.is_action_pressed("move_right"), "D-pad thumb-slide transitions move_left -> move_right cleanly")

	# 3. KEY_ESCAPE stops playtest cleanly and releases all touch inputs
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	ed._unhandled_input(esc)
	_expect(not ed.is_testing and not gm.is_custom_editor_mode and not snd.is_gameplay_mode, "KEY_ESCAPE stops playtest and resets editor/gameplay modes")
	_expect(not Input.is_action_pressed("move_right") and not Input.is_action_pressed("dash") and not Input.is_action_pressed("jump"), "Stopping playtest releases all stuck touch inputs")

	# 4. Stale _on_custom_level_completed timer cancelled by session counter
	ed._on_test_pressed()
	ed._on_custom_level_completed() # schedules 1.2s timer for session N
	ed._on_stop_test_pressed() # increments session to N+1
	ed._on_test_pressed() # increments session to N+2
	await create_timer(1.3).timeout
	_expect(ed.is_testing, "Stale _on_custom_level_completed await timer does NOT cancel a newer playtest session")

	# 5. _exit_tree cleans up is_custom_editor_mode, SoundManager gameplay mode & ALL autoload signals (verified via remove_child)
	root.remove_child(ed)
	_expect(not gm.is_custom_editor_mode and not snd.is_gameplay_mode, "LevelEditor _exit_tree resets GameManager.is_custom_editor_mode and SoundManager gameplay mode")
	_expect(
		not loc.language_changed.is_connected(ed._on_language_changed)
		and not gm.custom_player_died.is_connected(ed._on_custom_player_died)
		and not gm.custom_level_completed.is_connected(ed._on_custom_level_completed)
		and not gm.player_respawned.is_connected(ed._on_custom_player_respawned)
		and not sm.touch_layout_changed.is_connected(ed._apply_playtest_touch_layout),
		"LevelEditor _exit_tree disconnects all Autoload signals (verified on valid detached instance)"
	)
	ed.queue_free()
	await process_frame

	# 6. GameManager.go_to_main_menu resets level_deaths = 0
	gm.level_deaths = 10
	gm.go_to_main_menu()
	_expect(gm.level_deaths == 0, "GameManager.go_to_main_menu resets level_deaths to 0")

func _test_v130_wysiwyg_biomes_and_dynamic_viewport() -> void:
	var clm := root.get_node_or_null("/root/CustomLevelManager")
	var gm := root.get_node_or_null("/root/GameManager")
	# Ensure slot 5 is empty so we test default level generation cleanly
	var p5: String = clm.get_slot_path(5)
	if FileAccess.file_exists(p5):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p5))

	var ed := _instantiate_editor()
	await process_frame
	await process_frame

	# 1. Default empty level has ZERO pre-placed traps (only solid floor platforms)
	ed.current_slot = 5
	ed._load_slot(5)
	await process_frame
	var trap_count := 0
	var floor_count := 0
	for k in ed.cell_map:
		var t: String = str(ed.cell_map[k].get("type", ""))
		if t == "platform":
			floor_count += 1
		else:
			trap_count += 1
	_expect(trap_count == 0 and floor_count == ed._get_cols() - 2, "Default empty Zone Creator level has ZERO traps and full solid floor (floor=%d, traps=%d)" % [floor_count, trap_count])

	# 2. PreviewWorld uses PROCESS_MODE_DISABLED and renders real prefabs (SolidPlatform, Ceiling, LeftWall, RightWall, ExitDoor, PreviewPlayer)
	var pw: Node2D = ed.preview_world
	_expect(pw != null and pw.process_mode == Node.PROCESS_MODE_DISABLED, "PreviewWorld exists with PROCESS_MODE_DISABLED")
	var has_left := pw.get_node_or_null("LeftWall") != null
	var has_right := pw.get_node_or_null("RightWall") != null
	var ceil_prev := pw.get_node_or_null("Ceiling") as SolidPlatform
	var has_ceil := ceil_prev != null
	var has_door := pw.get_node_or_null("ExitDoor") != null
	var has_player := pw.get_node_or_null("PreviewPlayer") != null
	_expect(has_left and has_right and has_ceil and has_door and has_player, "PreviewWorld renders real LeftWall, RightWall, Ceiling, ExitDoor, and PreviewPlayer prefabs")
	_expect(
		ed.canvas.z_index > ceil_prev.z_index
		and ed.top_bar.z_index > ed.canvas.z_index
		and ed.bottom_palette.z_index > ed.canvas.z_index
		and ed.playtest_ui.z_index > ceil_prev.z_index
		and ed.toast_lbl.z_index >= ed.top_bar.z_index,
		"Editor HUD/Canvas/PlaytestUI z_index sits cleanly above Ceiling (ceil=%d canvas=%d top=%d playtest=%d toast=%d)" % [ceil_prev.z_index, ed.canvas.z_index, ed.top_bar.z_index, ed.playtest_ui.z_index, ed.toast_lbl.z_index]
	)

	# 3. Direct mobile touch painting places a real Spikes prefab into PreviewWorld
	ed.current_tool = "spikes"
	var st_down := InputEventScreenTouch.new()
	st_down.index = 0
	st_down.pressed = true
	st_down.position = Vector2(10 * 32 + 12, 11 * 32 + 12)
	ed._on_canvas_gui_input(st_down)
	var st_up := InputEventScreenTouch.new()
	st_up.index = 0
	st_up.pressed = false
	st_up.position = Vector2(10 * 32 + 12, 11 * 32 + 12)
	ed._on_canvas_gui_input(st_up)
	_expect(ed.cell_map.has("10_11") and str(ed.cell_map["10_11"].get("type", "")) == "spikes", "Direct InputEventScreenTouch places spikes on Canvas")
	var has_spike_prefab := false
	for c in pw.get_children():
		if c is SpikesTrap:
			has_spike_prefab = true
			break
	_expect(has_spike_prefab, "PreviewWorld immediately instantiates real SpikesTrap prefab")

	# 4. Indestructible room frame: Eraser at col 0 or col cols-1 cannot remove structural walls
	ed.current_tool = "erase"
	ed.last_placed_cell = Vector2i(-1, -1)
	ed._apply_tool_at_pos(Vector2(4.0, 10 * 32 + 8))
	_expect(pw.get_node_or_null("LeftWall") != null and pw.get_node_or_null("RightWall") != null and pw.get_node_or_null("Ceiling") != null, "Eraser cannot delete indestructible LeftWall, RightWall, or Ceiling")

	# 5. Clear button restores clean trap-free solid floor with ZERO traps
	ed._on_clear_pressed()
	var after_clear_traps := 0
	for k in ed.cell_map:
		if str(ed.cell_map[k].get("type", "")) != "platform":
			after_clear_traps += 1
	_expect(after_clear_traps == 0 and ed.cell_map.size() == ed._get_cols() - 2, "Clear restores clean trap-free floor across interior width")

	# 6. Biome switcher cycles 1 -> 2 -> 3 -> 1, updates AtmosphericBackdrop & GameManager chapter, saves & loads per slot
	_expect(ed.current_chapter == 1 and gm.get_current_chapter() == 1, "Initial biome is Chapter 1")
	ed._on_biome_pressed()
	_expect(ed.current_chapter == 2 and gm.get_current_chapter() == 2 and ed.backdrop._current_theme == "frost_peak", "Biome switcher advances to Chapter 2 (frost_peak)")
	ed._on_save_pressed()
	ed._on_biome_pressed()
	_expect(ed.current_chapter == 3 and gm.get_current_chapter() == 3 and ed.backdrop._current_theme == "emerald_woods", "Biome switcher advances to Chapter 3 (emerald_woods)")
	ed._on_biome_pressed()
	_expect(ed.current_chapter == 1 and gm.get_current_chapter() == 1 and ed.backdrop._current_theme == "twilight_mist", "Biome switcher wraps back to Chapter 1 (twilight_mist)")
	# Reload slot 5 -> must restore saved Chapter 2
	ed._load_slot(5)
	_expect(ed.current_chapter == 2 and gm.get_current_chapter() == 2, "Slot save/load persists per-slot biome chapter (Chapter 2)")

	# 7. Grid toggle switches show_grid cleanly
	_expect(ed.show_grid == true, "Grid starts enabled by default")
	ed._on_grid_pressed()
	_expect(ed.show_grid == false, "GridBtn toggles show_grid OFF")
	ed._on_grid_pressed()
	_expect(ed.show_grid == true, "GridBtn toggles show_grid back ON")

	# 8. Dynamic viewport expansion: ultrawide (1200x540) and tall (960x640)
	root.size = Vector2i(1200, 540)
	ed._on_viewport_size_changed()
	await process_frame
	_expect(ed._get_cols() == 37, "Ultrawide 1200x540 expands grid columns dynamically (cols=%d)" % ed._get_cols())
	ed._on_test_pressed()
	await process_frame
	var ceil_ultra := ed.playtest_world.get_node_or_null("Ceiling") as SolidPlatform
	_expect(ceil_ultra != null and ceil_ultra.platform_size.x >= 1200.0, "Ultrawide playtest Ceiling spans full 1200px+ width")
	var rw_ultra := ed.playtest_world.get_node_or_null("RightWall") as SolidPlatform
	var expected_rw_x := float((ed._get_cols() - 1) * ed.GRID_SIZE)
	_expect(
		rw_ultra != null
		and is_equal_approx(rw_ultra.position.x, expected_rw_x)
		and rw_ultra.position.x + rw_ultra.platform_size.x >= 1200.0,
		"Ultrawide 1200x540 RightWall sits flush with rightmost floor tile and extends past cw with 0px gap (x=%.1f, end=%.1f)" % [rw_ultra.position.x if rw_ultra else -1.0, (rw_ultra.position.x + rw_ultra.platform_size.x) if rw_ultra else -1.0]
	)
	_expect(ed.preview_world.get_child_count() == 0 and not ed.preview_world.visible, "Entering TEST clears & hides PreviewWorld cleanly")
	ed._on_stop_test_pressed()
	_expect(ed.preview_world.visible and ed.preview_world.get_child_count() > 0, "Stopping TEST restores PreviewWorld cleanly")

	# 9. TopBar 4-language (uz/ru/en/tr) zero-overlap audit at 960x540 across Grid ON/OFF
	root.size = Vector2i(960, 540)
	ed._on_viewport_size_changed()
	await process_frame
	var loc := root.get_node_or_null("/root/LocaleManager")
	var left_grp := ed.top_bar.get_node_or_null("LeftGroup") as Control
	var right_grp := ed.top_bar.get_node_or_null("RightGroup") as Control
	var topbar_no_overlap := true
	for lang in ["uz", "ru", "en", "tr"]:
		loc.set_language(lang)
		for grid_state in [true, false]:
			ed.show_grid = grid_state
			ed._update_grid_button()
			ed._apply_top_bar_layout()
			await process_frame
			var l_end: float = left_grp.get_rect().end.x
			var r_start: float = right_grp.get_rect().position.x
			if l_end >= r_start:
				topbar_no_overlap = false
				print("  [DEBUG] TopBar overlap in lang=%s grid=%s: left_end=%.1f >= right_start=%.1f" % [lang, str(grid_state), l_end, r_start])
	loc.set_language("uz")
	ed.show_grid = true
	ed._update_grid_button()
	_expect(topbar_no_overlap, "TopBar LeftGroup & RightGroup have ZERO overlap across all 4 languages (uz/ru/en/tr) & Grid ON/OFF at 960x540")

	# 10. Legacy v1.2.0 slot migration (no chapter key + legacy gx=0/gx=29 wall tiles)
	clm.save_custom_level(5, {
		"name": "Legacy v1.2.0",
		"player_spawn": [144, 384],
		"exit_door": [848, 384],
		"elements": [
			{"type": "platform", "gx": 0, "gy": 12, "x": 0, "y": 384},
			{"type": "platform", "gx": 29, "gy": 12, "x": 928, "y": 384},
			{"type": "platform", "gx": 10, "gy": 12, "x": 320, "y": 384},
			{"type": "spikes", "gx": 10, "gy": 11, "x": 320, "y": 352}
		]
	})
	ed._load_slot(5)
	await process_frame
	_expect(
		ed.current_chapter == 1
		and not ed.cell_map.has("0_12")
		and not ed.cell_map.has("29_12")
		and ed.cell_map.has("10_12")
		and ed.cell_map.has("10_11"),
		"Legacy v1.2.0 slot migrates cleanly (default Chapter 1, wall cols stripped, interior tiles preserved)"
	)

	# 11. Stacked floor FloorExtensions skips skirt when a cell exists directly below (gy + 1)
	var fr: int = ed._get_default_floor_row()
	ed.cell_map.clear()
	ed.cell_map["10_%d" % fr] = {"type": "platform", "gx": 10, "gy": fr, "x": 320, "y": fr * 32}
	ed.cell_map["10_%d" % (fr + 1)] = {"type": "platform", "gx": 10, "gy": fr + 1, "x": 320, "y": (fr + 1) * 32}
	ed._rebuild_preview_world()
	var ext_box: Node = ed.preview_world.get_node_or_null("FloorExtensions")
	_expect(
		ext_box != null
		and ext_box.get_node_or_null("FloorExtension_10_%d" % fr) == null
		and ext_box.get_node_or_null("FloorExtension_10_%d" % (fr + 1)) != null,
		"FloorExtensions avoids overlapping skirt when platform is stacked below at gy+1"
	)

	root.size = Vector2i(960, 640)
	ed._on_viewport_size_changed()
	await process_frame
	_expect(ed._get_max_row() > ed.MAX_ROW, "Tall 960x640 expands _get_max_row() dynamically (max_row=%d)" % ed._get_max_row())
	ed._on_test_pressed()
	await process_frame
	var lw_tall := ed.playtest_world.get_node_or_null("LeftWall") as SolidPlatform
	_expect(lw_tall != null and is_equal_approx(lw_tall.platform_size.y, 640.0), "Tall 960x640 playtest LeftWall spans full 640px height")
	ed._on_stop_test_pressed()

	# Restore default viewport & verify exit resets custom_editor_chapter_override
	root.size = Vector2i(960, 540)
	root.remove_child(ed)
	_expect(gm.custom_editor_chapter_override == 0, "LevelEditor _exit_tree resets GameManager.custom_editor_chapter_override to 0")
	ed.queue_free()
	await process_frame
