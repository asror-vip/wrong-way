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

const _USER_BACKUP_FILES := [
	"user://player_profile.json",
	"user://google_accounts.json",
	"user://save_data.json",
	"user://save_data.json.bak",
	"user://device_id.txt"
]

func _backup_user_files() -> Dictionary:
	var backup := {}
	for p in _USER_BACKUP_FILES:
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			if f:
				backup[p] = f.get_buffer(f.get_length())
				f.close()
	return backup

func _restore_user_files(backup: Dictionary) -> void:
	for p in _USER_BACKUP_FILES:
		if backup.has(p):
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f:
				f.store_buffer(backup[p])
				f.close()
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _run_all() -> void:
	var user_backup := _backup_user_files()
	print("=== Starting Wrong Way v1.3.0 Core Updates Verification ===")

	await _test_full_bleed_backgrounds_and_version()
	await _test_strict_offline_rewarded_ad_guard()
	await _test_level_select_and_win_overlay_offline_guard()
	await _test_leaderboard_google_only_stars_and_localization()
	await _test_profile_manager_cloud_overwrite_protection()
	await _test_desktop_google_oauth_sync_and_fallback()

	_restore_user_files(user_backup)

	print("\n=== v1.3.0 SUMMARY: %d checks, %d failures ===" % [_checks, _failures.size()])
	if _failures.is_empty():
		print("ALL v1.3.0 UPDATE CHECKS PASSED!")
		quit(0)
	else:
		for f in _failures:
			print("  FAILURE: " + f)
		quit(1)

func _test_full_bleed_backgrounds_and_version() -> void:
	var splash_scn := load("res://scenes/main/splash_screen.tscn") as PackedScene
	_expect(splash_scn != null, "splash_screen.tscn loads cleanly")
	var splash := splash_scn.instantiate() as Control
	var bg := splash.get_node_or_null("Background") as TextureRect
	_expect(bg != null and bg.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "SplashScreen Background uses stretch_mode=6 (KEEP_ASPECT_COVERED)")
	_expect(bg != null and bg.offset_left <= -36.0 and bg.offset_right >= 36.0 and bg.offset_top <= -20.0 and bg.offset_bottom >= 20.0, "SplashScreen Background has overscan offsets (-36/-20/+36/+20)")
	var ver_lbl := splash.get_node_or_null("BottomBox/VersionLabel") as Label
	_expect(ver_lbl != null and ver_lbl.text.contains("v1.3.0"), "SplashScreen VersionLabel displays v1.3.0 (got '%s')" % (ver_lbl.text if ver_lbl else "null"))
	splash.free()

	var backdrop_scn := load("res://scenes/objects/atmospheric_backdrop.tscn") as PackedScene
	_expect(backdrop_scn != null, "atmospheric_backdrop.tscn loads cleanly")
	var backdrop := backdrop_scn.instantiate() as Control
	var bg_tex := backdrop.get_node_or_null("BgTexture") as TextureRect
	_expect(bg_tex != null and bg_tex.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_COVERED, "AtmosphericBackdrop BgTexture uses stretch_mode=6 (KEEP_ASPECT_COVERED)")
	backdrop.free()

func _test_strict_offline_rewarded_ad_guard() -> void:
	var adm := root.get_node_or_null("/root/AdManager")
	_expect(adm != null, "AdManager autoload present")
	adm.force_offline_for_test = true
	_expect(not adm.is_rewarded_ready(), "AdManager.is_rewarded_ready() returns false when offline")

	# 1. Non-fallback rewarded ad (level unlock) MUST reject & NEVER grant reward when offline
	var st := {"reward": false, "unavail": false, "completed_granted": true}
	adm.rewarded_ad_completed.connect(func(g: bool): st["completed_granted"] = g, CONNECT_ONE_SHOT)

	adm.show_rewarded_ad(
		func(): st["reward"] = true,
		false,
		func(): st["unavail"] = true
	)
	_expect(not st["reward"], "AdManager strict offline guard NEVER calls on_reward when allow_fallback=false")
	_expect(st["unavail"], "AdManager strict offline guard invokes on_unavailable when allow_fallback=false")
	_expect(not st["completed_granted"], "AdManager emits rewarded_ad_completed(false) when rejected offline")

	# 2. Fallback-allowed rewarded ad (PauseModal 4th restart) MUST remain non-blocking when offline
	var pst := {"reward": false, "unavail": false}
	adm.show_rewarded_ad(
		func(): pst["reward"] = true,
		true,
		func(): pst["unavail"] = true
	)
	_expect(pst["reward"] and not pst["unavail"], "PauseModal fallback rewarded ad (allow_fallback=true) stays non-blocking when offline")

	# 3. Online probe URL uses game Supabase backend (not clients3.google.com) & mid-probe unload rejects cleanly
	var probe_url: String = adm._get_online_probe_url()
	_expect(probe_url.contains("/rest/v1/") and not probe_url.contains("clients3.google.com"), "AdManager online probe targets game Supabase backend (got '%s')" % probe_url)

	var mp := {"unavail": false}
	adm.force_offline_for_test = false
	adm._probing_network = true
	adm._rewarded_loaded = false
	adm._pending_unavailable_cb = func(): mp["unavail"] = true
	adm._on_net_probe_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
	_expect(mp["unavail"] and not adm._probing_network, "AdManager._on_net_probe_completed rejects cleanly if ad unloads mid-probe")

	adm.force_offline_for_test = false

func _test_level_select_and_win_overlay_offline_guard() -> void:
	var sm := root.get_node_or_null("/root/SaveManager")
	var adm := root.get_node_or_null("/root/AdManager")
	var prev_debug_unlock: bool = bool(sm.debug_unlock_all)
	sm.debug_unlock_all = false
	sm.reset_progress()
	# Simulate Level 1 completed with 1 star (5 deaths) so Level 2 stays locked & ad-unlockable
	sm.record_result(1, 25000.0, 5)
	_expect(not sm.is_level_unlocked(2) and sm.is_level_ad_unlockable(2), "Setup: Level 2 is locked and ad-unlockable")

	adm.force_offline_for_test = true

	# 1. LevelSelect offline ad-unlock attempt
	var ls_scn := load("res://scenes/main/level_select.tscn") as PackedScene
	var ls := ls_scn.instantiate() as Control
	root.add_child(ls)
	await process_frame
	await process_frame

	ls._request_ad_unlock_level(2)
	await process_frame
	_expect(not sm.is_level_unlocked(2), "LevelSelect offline ad-unlock NEVER unlocks Level 2")
	_expect(ls.offline_overlay != null and ls.offline_overlay.visible, "LevelSelect shows frosted OfflineOverlay when ad unavailable offline")
	_expect(ls._pending_ad_unlock_lvl == 2, "LevelSelect remembers pending level 2 for Retry")

	# Retry while still offline keeps overlay & keeps level locked
	ls.offline_overlay.retry_pressed.emit()
	await process_frame
	_expect(not sm.is_level_unlocked(2) and ls.offline_overlay.visible, "LevelSelect OfflineOverlay Retry while offline keeps Level 2 locked & re-shows overlay")

	# Going back online and pressing Retry unlocks Level 2 cleanly
	adm.force_offline_for_test = false
	ls.offline_overlay.retry_pressed.emit()
	await process_frame
	_expect(sm.is_level_unlocked(2), "LevelSelect OfflineOverlay Retry once online unlocks Level 2")

	ls.queue_free()
	await process_frame

	# 2. WinOverlay offline ad-unlock attempt
	sm.reset_progress()
	sm.record_result(1, 25000.0, 5)
	adm.force_offline_for_test = true

	var wo_scn := load("res://scenes/game/win_overlay.tscn") as PackedScene
	var wo := wo_scn.instantiate() as Control
	root.add_child(wo)
	await process_frame

	var loc := root.get_node_or_null("/root/LocaleManager")
	wo._on_level_completed(1, 25000.0, 5, 1)
	_expect(wo._next_requires_ad_unlock == true, "WinOverlay marks next level as requiring ad unlock after 1-star win")
	_expect(
		wo.subtitle != null and wo.subtitle.text == loc.t("win_1_star")
		and wo.next_btn != null and wo.next_btn.visible and wo.next_btn.text.contains(loc.t("btn_unlock_next_ad")),
		"WinOverlay on 1-star win displays 2-star requirement subtitle and ad-unlock Next button"
	)
	wo._on_next_pressed()
	await process_frame
	_expect(not sm.is_level_unlocked(2), "WinOverlay offline Next ad-unlock NEVER unlocks Level 2")
	_expect(wo._next_requires_ad_unlock == true, "WinOverlay preserves _next_requires_ad_unlock=true when offline")
	_expect(wo.offline_overlay != null and wo.offline_overlay.visible, "WinOverlay shows frosted OfflineOverlay when offline")

	adm.force_offline_for_test = false
	sm.debug_unlock_all = prev_debug_unlock
	wo.queue_free()
	await process_frame

func _test_leaderboard_google_only_stars_and_localization() -> void:
	var pm := root.get_node_or_null("/root/ProfileManager")
	var loc := root.get_node_or_null("/root/LocaleManager")
	var sm := root.get_node_or_null("/root/SaveManager")

	pm.auth_provider = "google"
	pm.email = "v130test@gmail.com"
	pm.player_id = "self-id"
	pm.player_tag = "WW-SELF"
	sm.reset_progress()
	sm.record_result(1, 10000.0, 0)

	var lm_scn := load("res://scenes/ui/leaderboard_modal.tscn") as PackedScene
	var lm := lm_scn.instantiate() as Control
	root.add_child(lm)
	await process_frame

	# 1. Query URL strictly filters auth_provider=eq.google and NEVER requests private email/device_id columns
	var q_url: String = lm._get_leaderboard_query_url()
	_expect(q_url.contains("auth_provider=eq.google") and not q_url.contains("email") and not q_url.contains("device_id"), "Leaderboard query URL filters auth_provider=eq.google and NEVER queries private email/device_id")
	_expect(pm.profile_loaded.is_connected(lm._on_profile_updated), "LeaderboardModal connects ProfileManager.profile_loaded for live cloud sync refresh")

	# 2. Client defensively filters out Guest rows, deduplicates own email, & computes stars robustly
	lm.visible = true
	var payload := JSON.stringify([
		{
			"id": "guest-1",
			"player_tag": "WW-G001",
			"username": "GuestTester",
			"avatar_url": "av_1",
			"auth_provider": "guest",
			"total_stars": 99,
			"save_data": {}
		},
		{
			"id": "other-self-id",
			"player_tag": "WW-DIFF",
			"email": "V130TEST@GMAIL.COM",
			"username": "DuplicateSelfByEmail",
			"avatar_url": "av_1",
			"auth_provider": "google",
			"total_stars": 72,
			"save_data": {}
		},
		{
			"id": "google-1",
			"player_tag": "WW-1111",
			"email": "realpro@gmail.com",
			"username": "RealGooglePro",
			"avatar_url": "av_2",
			"auth_provider": "google",
			"total_stars": 0,
			"save_data": {
				"total_stars": 2,
				"level_stars": {"1": 3, "2": 3, "3": 2},
				"level_best_times": {"1": 5000, "2": 4000, "3": 6000},
				"level_best_deaths": {"1": 0, "2": 1, "3": 2}
			}
		},
		{
			"id": "google-legacy-0s",
			"player_tag": "WW-2222",
			"email": "legacy@gmail.com",
			"username": "LegacyZeroSec",
			"avatar_url": "av_3",
			"auth_provider": "google",
			"total_stars": 8,
			"save_data": {}
		}
	])
	lm._on_http_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), payload.to_utf8_buffer())
	_expect(lm.remote_players.size() == 2, "Leaderboard filters out guest accounts & deduplicates own email (kept=%d)" % lm.remote_players.size())
	_expect(lm.remote_players.size() == 2 and int(lm.remote_players[0]["stars"]) == 8, "Leaderboard computes stars as max(col, sd.total_stars, sum(level_stars)) == 8")

	# 2b. Legacy corrupted 0s row (stars>0, time_sec==0) ranks BEHIND real timed player & hides "0s • 0 o'lim"
	var real_player := {"stars": 13, "time_sec": 420, "deaths": 5}
	var legacy_player := {"stars": 13, "time_sec": 0, "deaths": 0}
	_expect(lm._sort_players(real_player, legacy_player) and not lm._sort_players(legacy_player, real_player), "Leaderboard sorts real timed player ahead of corrupted 0s row with equal stars")
	var legacy_fmt_ok := true
	var expected_star_words := {"uz": "13 yulduz", "en": "13 stars", "ru": "13 звёзд", "tr": "13 yıldız"}
	for lang in expected_star_words.keys():
		loc.set_language(lang)
		var fmt: String = lm._format_stats_text(13, 0, 0)
		if fmt != expected_star_words[lang] or fmt.contains("0s"):
			legacy_fmt_ok = false
			print("  [DEBUG] Legacy 0s format mismatch in %s: '%s'" % [lang, fmt])
	_expect(legacy_fmt_ok, "Leaderboard displays stars-only (never '0s • 0 o'lim') for stars>0 & time_sec<=0 across all 4 languages")

	# 2c. Late profile_loaded sync deduplicates cached remote_players self row in _refresh_list()
	lm.remote_players.append({
		"id": "late-sync-self-id",
		"player_tag": "WW-6336",
		"email": "V130TEST@GMAIL.COM",
		"name": "LateSelfDup",
		"avatar": "avatar_player",
		"stars": 72,
		"time_sec": 300,
		"deaths": 4,
		"is_me": false
	})
	lm._refresh_list()
	# Should render 2 real remote players + 1 self = 3 rows (NOT 4 with duplicate LateSelfDup)
	_expect(lm.list_box.get_child_count() == 3, "Leaderboard _refresh_list() deduplicates cached self row after late profile sync (rows=%d)" % lm.list_box.get_child_count())

	# 3. Localized stats row in all 4 languages (uz, ru, en, tr)
	var expected_tokens := {
		"uz": ["yulduz", "o'lim"],
		"en": ["stars", "deaths"],
		"ru": ["звёзд", "смертей"],
		"tr": ["yıldız", "ölüm"]
	}
	var all_langs_ok := true
	for lang in expected_tokens.keys():
		loc.set_language(lang)
		lm._refresh_list()
		var txt: String = lm.my_stats_label.text if lm.my_stats_label else ""
		for tok in expected_tokens[lang]:
			if not txt.contains(tok):
				all_langs_ok = false
				print("  [DEBUG] Missing token '%s' in lang '%s': '%s'" % [tok, lang, txt])
	_expect(all_langs_ok, "Leaderboard stats row localizes properly across all 4 languages (uz/ru/en/tr)")

	loc.set_language("uz")
	lm.queue_free()
	await process_frame

func _test_profile_manager_cloud_overwrite_protection() -> void:
	var pm := root.get_node_or_null("/root/ProfileManager")
	var sm := root.get_node_or_null("/root/SaveManager")

	pm.auth_provider = "google"
	pm.email = "cloudguard@gmail.com"
	pm.player_id = "cloud-guard-id"
	pm.is_ready_online = true
	pm._last_cloud_stars = 0

	# Server returns profile with 15 cloud stars
	pm._apply_profile_dict({
		"id": "cloud-guard-id",
		"player_tag": "WW-3532",
		"username": "CloudHero",
		"email": "cloudguard@gmail.com",
		"auth_provider": "google",
		"total_stars": 15,
		"save_data": {}
	})
	_expect(pm._last_cloud_stars == 15, "ProfileManager tracks _last_cloud_stars from server profile (got %d)" % pm._last_cloud_stars)

	# Simulate fresh-install 0-star local save calling sync_save_to_cloud()
	sm.reset_progress()
	if pm.http_cloud.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		pm.http_cloud.cancel_request()
	pm.sync_save_to_cloud()
	var status_after: int = pm.http_cloud.get_http_client_status()
	_expect(status_after == HTTPClient.STATUS_DISCONNECTED, "ProfileManager.sync_save_to_cloud() blocks empty 0-star local save from overwriting 15-star cloud profile")

func _test_desktop_google_oauth_sync_and_fallback() -> void:
	var pm := root.get_node_or_null("/root/ProfileManager")
	var gas := root.get_node_or_null("/root/GoogleAuthService")
	var sm := root.get_node_or_null("/root/SaveManager")
	_expect(pm != null and gas != null, "ProfileManager and GoogleAuthService autoloads present")

	# 1. Desktop OAuth _on_user_info_completed MUST wait for ProfileManager.google_login_finished (NOT emit auth_succeeded immediately)
	var auth_state := {"emitted": false, "email": ""}
	var on_ok := func(d: Dictionary):
		auth_state["emitted"] = true
		auth_state["email"] = str(d.get("email", ""))
	gas.auth_succeeded.connect(on_ok)

	sm.reset_progress()
	var user_json := JSON.stringify({
		"email": "desktopsync@gmail.com",
		"user_metadata": {"full_name": "Asror Desktop"}
	})
	gas._on_user_info_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), user_json.to_utf8_buffer())
	_expect(not auth_state["emitted"], "Desktop Google OAuth does NOT emit auth_succeeded before ProfileManager cloud sync finishes")
	_expect(pm.google_login_finished.is_connected(gas._on_profile_google_sync_done), "Desktop Google OAuth connects to ProfileManager.google_login_finished")

	# Cancel any live HTTP started by login_with_google and simulate RPC returning row without save_data -> public-column id fallback GET
	if pm.http_google and pm.http_google.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		pm.http_google.cancel_request()
	var fb_url: String = pm._get_google_fallback_query_url("cloud-asror-uuid")
	_expect(not fb_url.contains("email") and not fb_url.contains("select=*"), "ProfileManager fallback query NEVER requests private email or select=*")
	var partial_rpc := JSON.stringify({
		"id": "cloud-asror-uuid",
		"player_tag": "WW-6336",
		"username": "Asror",
		"auth_provider": "google"
	})
	pm._on_google_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), partial_rpc.to_utf8_buffer())
	if pm.http_google_fallback and pm.http_google_fallback.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		pm.http_google_fallback.cancel_request()

	var fallback_rows := JSON.stringify([
		{
			"id": "cloud-asror-uuid",
			"player_tag": "WW-6336",
			"username": "Asror",
			"avatar_url": "av_3",
			"auth_provider": "google",
			"total_stars": 6,
			"save_data": {
				"total_stars": 6,
				"level_stars": {"1": 3, "2": 3},
				"level_best_times": {"1": 5000, "2": 6000},
				"level_best_deaths": {"1": 0, "2": 1}
			}
		}
	])
	pm._on_google_fallback_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), fallback_rows.to_utf8_buffer())
	_expect(auth_state["emitted"] and auth_state["email"] == "desktopsync@gmail.com", "Desktop Google OAuth emits auth_succeeded AFTER ProfileManager cloud sync completes")
	_expect(pm.player_tag == "WW-6336" and pm.player_id == "cloud-asror-uuid" and sm.get_total_stars() == 6 and pm.email == "desktopsync@gmail.com", "ProfileManager id fallback GET restores cloud player_tag (WW-6336), id, email, and merges save_data stars (got %d)" % sm.get_total_stars())

	if gas.auth_succeeded.is_connected(on_ok):
		gas.auth_succeeded.disconnect(on_ok)
	if pm.http_cloud and pm.http_cloud.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		pm.http_cloud.cancel_request()
