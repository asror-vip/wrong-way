extends Control
class_name WinOverlay

const OfflineOverlayScript := preload("res://scripts/ui/offline_overlay.gd")

@onready var crown_icon: TextureRect = $CrownIcon
@onready var spotlight_fx: Control = $SpotlightFX
@onready var line_accent: Control = $LineAccent
@onready var win_title: Label = $WinTitle
@onready var subtitle: Label = $Subtitle
@onready var star_box: HBoxContainer = $StarBox
@onready var stats_label: Label = $StatsLabel
@onready var next_btn: Button = $BtnRow/NextBtn
@onready var replay_btn: Button = $BtnRow/ReplayBtn
@onready var map_btn: Button = $MapBtn
@onready var home_btn: Button = $HomeBtn

var last_lvl: int = 1
var last_time_ms: float = 0.0
var last_deaths: int = 0
var last_stars: int = 1
var anim_time: float = 0.0
var _next_requires_ad_unlock: bool = false
var offline_overlay: Control = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if not GameManager.level_completed.is_connected(_on_level_completed):
		GameManager.level_completed.connect(_on_level_completed)
	if not GameManager.level_started.is_connected(_on_level_started_hide):
		GameManager.level_started.connect(_on_level_started_hide)
	if not DuelService.match_finished.is_connected(_on_duel_match_finished):
		DuelService.match_finished.connect(_on_duel_match_finished)
	if not LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.connect(_on_language_changed)
	
	if spotlight_fx:
		spotlight_fx.draw.connect(_on_spotlight_draw)
	if line_accent:
		line_accent.draw.connect(_on_line_accent_draw)
		
	_setup_icons()
	
	if next_btn: next_btn.pressed.connect(_on_next_pressed)
	if replay_btn: replay_btn.pressed.connect(_on_replay_pressed)
	if map_btn: map_btn.pressed.connect(_on_map_pressed)
	if home_btn: home_btn.pressed.connect(_on_home_pressed)
	_setup_offline_overlay()

func _setup_offline_overlay() -> void:
	if offline_overlay != null:
		return
	offline_overlay = OfflineOverlayScript.new()
	offline_overlay.name = "OfflineOverlay"
	offline_overlay.show_close_button = true
	offline_overlay.z_index = 100
	add_child(offline_overlay)
	offline_overlay.retry_pressed.connect(_on_next_pressed)

func _show_offline_overlay() -> void:
	if offline_overlay == null:
		_setup_offline_overlay()
	if offline_overlay and offline_overlay.has_method("show_overlay"):
		offline_overlay.show_overlay()

func _exit_tree() -> void:
	if GameManager:
		if GameManager.level_completed.is_connected(_on_level_completed):
			GameManager.level_completed.disconnect(_on_level_completed)
		if GameManager.level_started.is_connected(_on_level_started_hide):
			GameManager.level_started.disconnect(_on_level_started_hide)
	if DuelService and DuelService.match_finished.is_connected(_on_duel_match_finished):
		DuelService.match_finished.disconnect(_on_duel_match_finished)
	if LocaleManager and LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.disconnect(_on_language_changed)

func _on_level_started_hide(_lvl: int) -> void:
	if offline_overlay and offline_overlay.has_method("hide_overlay"):
		offline_overlay.hide_overlay()
	visible = false

func _process(delta: float) -> void:
	if visible and crown_icon:
		anim_time += delta * 2.0
		# Crown yumshoq yuqoriga-pastga tebranishi
		crown_icon.position.y = 85.0 + sin(anim_time) * 3.5

func _setup_icons() -> void:
	if crown_icon:
		crown_icon.texture = IconFactory.get_icon("crown", 1.8)
	if next_btn:
		next_btn.icon = IconFactory.get_icon("play_dark", 0.85)
	if replay_btn:
		replay_btn.icon = IconFactory.get_icon("restart", 0.8)
	if map_btn:
		map_btn.icon = IconFactory.get_icon("circle_btn_back", 1.0)
		map_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		map_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	if home_btn:
		home_btn.icon = IconFactory.get_icon("circle_btn_home", 1.0)
		home_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		home_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER

func _on_spotlight_draw() -> void:
	if not spotlight_fx: return
	var center_x := spotlight_fx.size.x * 0.5
	
	# Yumshoq spotlight nuri (tepadan pastga kengayuvchi)
	var top_w := 60.0
	var bot_w := 240.0
	var beam_h := 380.0
	
	var outer_poly := PackedVector2Array([
		Vector2(center_x - top_w, 0.0),
		Vector2(center_x + top_w, 0.0),
		Vector2(center_x + bot_w, beam_h),
		Vector2(center_x - bot_w, beam_h)
	])
	spotlight_fx.draw_colored_polygon(outer_poly, Color(0.9, 0.95, 1.0, 0.04))
	
	var inner_poly := PackedVector2Array([
		Vector2(center_x - 30.0, 0.0),
		Vector2(center_x + 30.0, 0.0),
		Vector2(center_x + 140.0, beam_h - 40.0),
		Vector2(center_x - 140.0, beam_h - 40.0)
	])
	spotlight_fx.draw_colored_polygon(inner_poly, Color(0.95, 0.98, 1.0, 0.03))
	
	# Yulduzlar atrofidagi olmos uchqunlari (reference rasmdagidek)
	var diamonds := [
		Vector2(center_x - 150.0, 160.0), Vector2(center_x + 150.0, 150.0),
		Vector2(center_x - 180.0, 240.0), Vector2(center_x + 180.0, 245.0),
		Vector2(center_x - 130.0, 280.0), Vector2(center_x + 130.0, 285.0)
	]
	for pt in diamonds:
		_draw_diamond(spotlight_fx, pt, 3.5, Color(1, 1, 1, 0.35))

func _draw_diamond(canvas: Control, center: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		Vector2(center.x, center.y - r),
		Vector2(center.x + r, center.y),
		Vector2(center.x, center.y + r),
		Vector2(center.x - r, center.y)
	])
	canvas.draw_colored_polygon(pts, col)

func _on_line_accent_draw() -> void:
	if not line_accent: return
	var w := line_accent.size.x
	var cy := line_accent.size.y / 2.0
	var cx := w / 2.0
	
	# Markazida uzilish bo'lgan nafis chiziq
	var col_edge := Color(1, 1, 1, 0.05)
	var col_mid := Color(1, 1, 1, 0.45)
	line_accent.draw_line(Vector2(20, cy), Vector2(cx - 30, cy), col_mid, 1.0)
	line_accent.draw_line(Vector2(cx + 30, cy), Vector2(w - 20, cy), col_mid, 1.0)
	# Markaziy olmos
	_draw_diamond(line_accent, Vector2(cx, cy), 3.0, Color(1, 1, 1, 0.6))

func _on_language_changed(_lang: String) -> void:
	if visible:
		_render_win_data()

func restore_result(data: Dictionary) -> void:
	if data.is_empty():
		return
	_on_level_completed(
		data.get("lvl", GameManager.current_level_id),
		data.get("time_ms", 0.0),
		data.get("deaths", 0),
		data.get("stars", 1)
	)

func _on_level_completed(lvl: int, time_ms: float, deaths: int, stars: int) -> void:
	last_lvl = lvl
	last_time_ms = time_ms
	last_deaths = deaths
	last_stars = stars
	
	if GameManager.is_duel_mode:
		# Duel rejimida finishni serverga yuborish
		DuelService.claim_finish(time_ms, deaths)
		return

	_render_win_data()
	visible = true
	if spotlight_fx: spotlight_fx.queue_redraw()
	if line_accent: line_accent.queue_redraw()

func _on_duel_match_finished(is_victory: bool, _winner_id: String) -> void:
	if not GameManager.is_duel_mode:
		return
	get_tree().paused = true
	visible = true
	
	if last_time_ms <= 0.0:
		last_time_ms = float(Time.get_ticks_msec()) - GameManager.level_start_time
		last_deaths = GameManager.level_deaths
	
	if is_victory:
		if win_title: win_title.text = "VICTORY"
		if subtitle: subtitle.text = "Siz duelda g'alaba qozondingiz!"
		SoundManager.play("win")
	else:
		if win_title: win_title.text = "DEFEAT"
		if subtitle: subtitle.text = "Raqibingiz marraga birinchi yetdi!"
		SoundManager.play("death")
		
	if stats_label:
		var time_sec: int = maxi(1, int(round(last_time_ms / 1000.0)))
		stats_label.text = LocaleManager.t("win_stats", [time_sec, last_deaths])
		
	if next_btn:
		next_btn.text = "  Lobbyga qaytish"
		next_btn.visible = true
		
	if spotlight_fx: spotlight_fx.queue_redraw()
	if line_accent: line_accent.queue_redraw()

func _render_win_data() -> void:
	if win_title:
		win_title.text = LocaleManager.t("level_complete")
	
	var next_lvl := last_lvl + 1
	var next_unlocked := last_lvl < 60 and SaveManager.is_level_unlocked(next_lvl)
	var next_ad_unlockable := last_lvl < 60 and not next_unlocked and SaveManager.is_level_ad_unlockable(next_lvl)
	_next_requires_ad_unlock = next_ad_unlockable

	if subtitle:
		if last_lvl == 60:
			subtitle.text = LocaleManager.t("win_all_60_complete")
		elif last_lvl == 20 and not SaveManager.is_chapter_unlocked(2):
			subtitle.text = "2-bobni ochish uchun 1-bobda kamida 50 yulduz to'plang (%d/50)" % SaveManager.get_chapter_stars(1)
		elif last_lvl == 40 and not SaveManager.is_chapter_unlocked(3):
			subtitle.text = "3-bobni ochish uchun 2-bobda kamida 55 yulduz to'plang (%d/55)" % SaveManager.get_chapter_stars(2)
		elif not next_unlocked and last_stars < 2:
			subtitle.text = LocaleManager.t("win_1_star")
		else:
			subtitle.text = LocaleManager.t("great_job")
		
	# 3 ta katta yulduz (glowing oq yulduzlar)
	if star_box:
		for child in star_box.get_children():
			child.queue_free()
		for s in range(3):
			var is_earned := (s < last_stars)
			var icon_key := "star_white" if is_earned else "star_dim"
			var star_icon := IconFactory.create_texture_rect(icon_key, Vector2(44, 44), 1.7)
			star_box.add_child(star_icon)
			
	if stats_label:
		var time_sec: int = maxi(1, int(round(last_time_ms / 1000.0)))
		stats_label.text = LocaleManager.t("win_stats", [time_sec, last_deaths])
		
	if next_btn:
		if next_unlocked:
			next_btn.icon = IconFactory.get_icon("play_dark", 0.85)
			next_btn.text = "  " + LocaleManager.t("btn_next_lvl")
			next_btn.visible = true
		elif next_ad_unlockable:
			next_btn.icon = IconFactory.get_icon("video_ad", 0.85)
			next_btn.text = "  " + LocaleManager.t("btn_unlock_next_ad")
			next_btn.visible = true
		else:
			next_btn.visible = false
		
	if replay_btn:
		replay_btn.text = "  " + LocaleManager.t("btn_restart")

func _on_next_pressed() -> void:
	SoundManager.play("click")
	if GameManager.is_duel_mode:
		visible = false
		GameManager.is_duel_mode = false
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/multiplayer/multiplayer_menu.tscn")
		return
	var next_lvl := last_lvl + 1
	if next_lvl > 60:
		return
	if not SaveManager.is_level_unlocked(next_lvl) and not _next_requires_ad_unlock:
		return
	if _next_requires_ad_unlock and not SaveManager.is_level_unlocked(next_lvl):
		var adm = get_node_or_null("/root/AdManager")
		if adm and adm.has_method("show_rewarded_ad"):
			adm.show_rewarded_ad(
				func():
					SaveManager.unlock_level_via_ad(next_lvl)
					_next_requires_ad_unlock = false
					if offline_overlay and offline_overlay.has_method("hide_overlay"):
						offline_overlay.hide_overlay()
					visible = false
					GameManager.start_game(next_lvl),
				false,
				func():
					_show_offline_overlay()
			)
			return
		_show_offline_overlay()
		return
	visible = false
	GameManager.start_game(next_lvl)

func _on_replay_pressed() -> void:
	SoundManager.play("click")
	visible = false
	if GameManager.is_duel_mode:
		get_tree().paused = false
		last_time_ms = 0.0
		if DuelService.is_bot_duel:
			var ch: int = 1 if last_lvl <= 20 else (2 if last_lvl <= 40 else 3)
			var lvl_in_ch: int = ((last_lvl - 1) % 20) + 1
			DuelService.setup_bot_duel(ch, lvl_in_ch)
			GameManager.start_duel_game(last_lvl, randi())
			return
		else:
			GameManager.is_duel_mode = false
			get_tree().change_scene_to_file("res://scenes/multiplayer/multiplayer_menu.tscn")
			return
	GameManager.start_game(last_lvl)

func _on_map_pressed() -> void:
	SoundManager.play("click")
	visible = false
	if GameManager.is_duel_mode:
		GameManager.is_duel_mode = false
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/multiplayer/multiplayer_menu.tscn")
		return
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		sm.navigation_source = "result_modal"
		sm.return_level_num = last_lvl
		sm.should_restore_result_modal = true
		sm.pending_result_data = {
			"lvl": last_lvl,
			"time_ms": last_time_ms,
			"deaths": last_deaths,
			"stars": last_stars
		}
	GameManager.go_to_level_select()

func _on_home_pressed() -> void:
	SoundManager.play("click")
	visible = false
	if GameManager.is_duel_mode:
		GameManager.is_duel_mode = false
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/multiplayer/multiplayer_menu.tscn")
		return
	var sm = get_node_or_null("/root/SaveManager")
	if sm:
		sm.navigation_source = "home_menu"
		sm.should_restore_result_modal = false
	GameManager.go_to_main_menu()
