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

func _run_all() -> void:
	print("=== Starting Wrong Way v1.3.0 Core Updates Verification ===")

	await _test_full_bleed_backgrounds_and_version()
	await _test_strict_offline_rewarded_ad_guard()
	await _test_level_select_and_win_overlay_offline_guard()
	await _test_leaderboard_google_only_stars_and_localization()
	await _test_profile_manager_cloud_overwrite_protection()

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

	wo._on_level_completed(1, 25000.0, 5, 1)
	_expect(wo._next_requires_ad_unlock == true, "WinOverlay marks next level as requiring ad unlock after 1-star win")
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

	# 1. Query URL strictly filters auth_provider=eq.google
	var q_url: String = lm._get_leaderboard_query_url()
	_expect(q_url.contains("auth_provider=eq.google") and q_url.contains("auth_provider"), "Leaderboard query URL filters strictly for auth_provider=eq.google")

	# 2. Client defensively filters out Guest rows & computes stars robustly from col/sd/sum(level_stars)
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
			"id": "google-1",
			"player_tag": "WW-1111",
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
		}
	])
	lm._on_http_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), payload.to_utf8_buffer())
	_expect(lm.remote_players.size() == 1, "Leaderboard filters out guest accounts client-side (kept=%d)" % lm.remote_players.size())
	_expect(lm.remote_players.size() == 1 and int(lm.remote_players[0]["stars"]) == 8, "Leaderboard computes stars as max(col, sd.total_stars, sum(level_stars)) == 8")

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
