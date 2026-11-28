extends Node

# ProfileManager - Wrong Way Player Identity & Auth System
# - Manages Device UUID, Supabase Player Tag (e.g. WW-4467), Username & Avatar
# - Local caching in user://player_profile.json
# - Seamless background sync with Supabase profiles table via Env configuration

signal profile_loaded(profile_data: Dictionary)
signal profile_updated(profile_data: Dictionary)
signal google_login_finished(success: bool, error_msg: String)

const PROFILE_CACHE_PATH := "user://player_profile.json"
const FRIENDS_CACHE_PATH := "user://saved_friends.json"
const GOOGLE_ACCOUNTS_PATH := "user://google_accounts.json"
const DEVICE_ID_PATH := "user://device_id.txt"

var device_id: String = ""
var player_id: String = ""
var player_tag: String = "WW-0000"
var username: String = "Player"
var avatar_index: int = 1
var auth_provider: String = "guest"
var email: String = ""
var has_chosen_auth: bool = false
var skip_loading_to_auth: bool = false
var is_ready_online: bool = false
var saved_friends: Array = []

var http_guest: HTTPRequest
var http_google: HTTPRequest
var http_google_fallback: HTTPRequest
var http_update: HTTPRequest
var http_cloud: HTTPRequest
var _cloud_sync_pending: bool = false
var _last_cloud_stars: int = 0
var _pending_google_rpc_profile: Dictionary = {}
var _pending_google_rpc_error: String = ""

var id_overlay: CanvasLayer
var id_corner_lbl: Label

func _ready() -> void:
	http_guest = HTTPRequest.new()
	http_guest.name = "ProfileGuestHTTP"
	http_guest.timeout = 6.0
	add_child(http_guest)
	http_guest.request_completed.connect(_on_guest_completed)
	
	http_google = HTTPRequest.new()
	http_google.name = "ProfileGoogleHTTP"
	http_google.timeout = 6.0
	add_child(http_google)
	http_google.request_completed.connect(_on_google_completed)

	http_google_fallback = HTTPRequest.new()
	http_google_fallback.name = "ProfileGoogleFallbackHTTP"
	http_google_fallback.timeout = 6.0
	add_child(http_google_fallback)
	http_google_fallback.request_completed.connect(_on_google_fallback_completed)
	
	http_update = HTTPRequest.new()
	http_update.name = "ProfileUpdateHTTP"
	http_update.timeout = 6.0
	add_child(http_update)
	http_update.request_completed.connect(_on_update_completed)

	http_cloud = HTTPRequest.new()
	http_cloud.name = "ProfileCloudHTTP"
	http_cloud.timeout = 6.0
	add_child(http_cloud)
	http_cloud.request_completed.connect(_on_cloud_completed)

	_load_or_create_device_id()
	_load_local_profile()
	_load_saved_friends()
	_setup_corner_id_overlay()
	
	# Agar avval Google bilan kirgan bo'lsa, Google profili va bulutli saqlash sinxronlanadi.
	# Mehmon esa faqat kirish usulini tanlaganidan keyingina (has_chosen_auth) serverdan ID oladi
	# va hech qachon eski qurilma ID'si orqali o'chirilgan yutuqlarni tiklamaydi.
	if auth_provider == "google" and not email.is_empty():
		login_with_google(email, username)
	elif has_chosen_auth:
		sync_with_supabase()

func _load_or_create_device_id() -> void:
	if FileAccess.file_exists(DEVICE_ID_PATH):
		var f := FileAccess.open(DEVICE_ID_PATH, FileAccess.READ)
		if f:
			device_id = f.get_as_text().strip_edges()
			f.close()

	# Har bir yangi o'rnatish / "Barcha ma'lumotlarni tozalash" uchun YANGI tasodifiy ID.
	# Hech qachon OS.get_unique_id() (doimiy ANDROID_ID) ishlatilmaydi!
	if device_id.is_empty():
		randomize()
		device_id = "dev_%d_%08x_%08x" % [
			Time.get_unix_time_from_system(),
			randi(),
			randi()
		]
		var f := FileAccess.open(DEVICE_ID_PATH, FileAccess.WRITE)
		if f:
			f.store_string(device_id)
			f.close()

func _load_local_profile() -> void:
	if FileAccess.file_exists(PROFILE_CACHE_PATH):
		var f := FileAccess.open(PROFILE_CACHE_PATH, FileAccess.READ)
		if f:
			var txt := f.get_as_text()
			f.close()
			var parsed = JSON.parse_string(txt)
			if parsed is Dictionary:
				_apply_profile_dict(parsed)

func get_name_from_email(e: String) -> String:
	var prefix := e.split("@")[0].strip_edges()
	var letters := ""
	for i in range(prefix.length()):
		var ch := prefix[i]
		if not ch.is_valid_int():
			letters += ch
	if letters.length() >= 3:
		return letters.capitalize()
	return prefix.capitalize()

func _apply_profile_dict(data: Dictionary) -> void:
	if data.has("id"): player_id = str(data["id"])
	if data.has("player_tag"): player_tag = str(data["player_tag"])
	
	if data.has("email") and data["email"] != null and typeof(data["email"]) == TYPE_STRING:
		var raw_e: String = str(data["email"]).strip_edges()
		if raw_e != "<null>" and raw_e != "null" and not raw_e.is_empty():
			email = raw_e
		else:
			email = ""
	else:
		email = ""
		
	if data.has("username"):
		var raw_u: String = str(data["username"]).strip_edges()
		if (raw_u.is_empty() or raw_u.to_lower() == "player") and not email.is_empty():
			username = get_name_from_email(email)
		elif not raw_u.is_empty():
			username = raw_u
		else:
			username = "Player"
			
	if data.has("avatar_url"):
		var av: String = str(data["avatar_url"])
		if av.begins_with("av_"):
			avatar_index = av.trim_prefix("av_").to_int()
		else:
			avatar_index = 1
	else:
		avatar_index = 1
		
	if avatar_index < 1 or avatar_index > 5:
		avatar_index = 1
		
	if not email.is_empty() and email.contains("@"):
		auth_provider = "google"
	elif data.has("auth_provider"):
		var server_provider := str(data["auth_provider"])
		if auth_provider == "guest" and email.is_empty() and server_provider == "google":
			pass
		else:
			auth_provider = server_provider
	
	if data.has("has_chosen_auth"):
		has_chosen_auth = bool(data["has_chosen_auth"])
	elif auth_provider == "google" and not email.is_empty():
		has_chosen_auth = true

	# Bulutdan kelgan yutuqlarni FAQAT Google hisobi ulangan bo'lsa tiklaymiz (Mehmon lokal qoladi)
	if auth_provider == "google" and not email.is_empty():
		var cloud_stars: int = int(data.get("total_stars", 0))
		if data.has("save_data") and data["save_data"] is Dictionary:
			var sd: Dictionary = data["save_data"]
			cloud_stars = maxi(cloud_stars, int(sd.get("total_stars", 0)))
			var ls = sd.get("level_stars", {})
			if ls is Dictionary:
				var sum_s: int = 0
				for k in ls.keys():
					sum_s += clampi(int(ls[k]), 0, 3)
				cloud_stars = maxi(cloud_stars, sum_s)
			var save_sys = get_node_or_null("/root/SaveManager")
			if save_sys and save_sys.has_method("merge_cloud_save"):
				save_sys.merge_cloud_save(sd)
		_last_cloud_stars = maxi(_last_cloud_stars, cloud_stars)
	
	_update_corner_id_text()
	profile_loaded.emit(get_profile_dict())

func get_profile_dict() -> Dictionary:
	return {
		"id": player_id,
		"player_tag": player_tag,
		"username": username,
		"email": email,
		"avatar_index": avatar_index,
		"avatar_url": "av_" + str(avatar_index),
		"auth_provider": auth_provider,
		"device_id": device_id,
		"has_chosen_auth": has_chosen_auth
	}

# -------------------------------------------------------------
# Supabase Guest Sync
# -------------------------------------------------------------
func sync_with_supabase() -> void:
	if not http_guest:
		return
	if http_guest.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		http_guest.cancel_request()
		
	var url: String = Env.get_supabase_url() + "/rest/v1/rpc/register_or_login_guest"
	var anon_key: String = Env.get_supabase_anon_key()
	var headers := [
		"apikey: " + anon_key,
		"Authorization: Bearer " + anon_key,
		"Content-Type: application/json"
	]
	var payload := JSON.stringify({
		"p_device_id": device_id,
		"p_username": username,
		"p_avatar_url": "av_" + str(avatar_index)
	})
	http_guest.request(url, headers, HTTPClient.METHOD_POST, payload)

func _on_guest_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var txt := body.get_string_from_utf8()
		var parsed = JSON.parse_string(txt)
		if parsed is Dictionary and parsed.has("id"):
			_apply_profile_dict(parsed)
			_save_local_cache(get_profile_dict())
			is_ready_online = true
			print("ProfileManager: Mehmon sifatida ulandi: ", username, " (", player_tag, ")")
			profile_updated.emit(get_profile_dict())
			sync_save_to_cloud()
	else:
		print("ProfileManager: Mehmon oflayn rejimda (HTTP %d)" % response_code)

# -------------------------------------------------------------
# Supabase Google Login / Link
# -------------------------------------------------------------
func login_with_google(google_email: String, display_name: String = "") -> void:
	if not http_google:
		return
	var clean_email := google_email.strip_edges().to_lower()
	if clean_email.is_empty() or clean_email == "<null>" or clean_email == "null" or not clean_email.contains("@"):
		print("ProfileManager: Noto'g'ri email bilan Google kirish bekor qilindi: ", clean_email)
		return
		
	var clean_name := display_name.strip_edges()
	if clean_name.is_empty() or clean_name.to_lower() == "player":
		clean_name = get_name_from_email(clean_email)

	# Boshqa Google hisobiga almashtirilganda avvalgi hisob yutuqlari aralashib ketmasligi uchun tozalash
	if auth_provider == "google" and not email.is_empty() and email != clean_email:
		var save_sys = get_node_or_null("/root/SaveManager")
		if save_sys and save_sys.has_method("reset_progress"):
			save_sys.reset_progress()
		player_id = ""
		is_ready_online = false
		_last_cloud_stars = 0

	username = clean_name
	email = clean_email
	auth_provider = "google"
	has_chosen_auth = true
	_save_local_cache(get_profile_dict())
	profile_updated.emit(get_profile_dict())
	
	add_known_google_account(clean_email, clean_name)
	
	print("ProfileManager: Google orqali kirish so'rovi yuborilmoqda: ", clean_email, " (", clean_name, ")")
	
	if http_google.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		http_google.cancel_request()
	if http_google_fallback and http_google_fallback.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		http_google_fallback.cancel_request()
	_pending_google_rpc_profile.clear()
	_pending_google_rpc_error = ""

	var url: String = Env.get_supabase_url() + "/rest/v1/rpc/login_or_link_google"
	var anon_key: String = Env.get_supabase_anon_key()
	var headers := [
		"apikey: " + anon_key,
		"Authorization: Bearer " + anon_key,
		"Content-Type: application/json"
	]
	var payload := JSON.stringify({
		"p_device_id": device_id,
		"p_email": clean_email,
		"p_username": clean_name,
		"p_avatar_url": "av_" + str(avatar_index)
	})
	var err := http_google.request(url, headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		_pending_google_rpc_error = "Google kirish so'rovini yuborib bo'lmadi"
		google_login_finished.emit(false, _pending_google_rpc_error)

func _has_non_empty_save_data(row: Dictionary) -> bool:
	if not row.has("save_data"):
		return false
	var sd = row["save_data"]
	return sd is Dictionary and not (sd as Dictionary).is_empty()

func _finish_google_profile_apply(row: Dictionary) -> void:
	has_chosen_auth = true
	if not email.is_empty() and (not row.has("email") or str(row.get("email", "")).is_empty()):
		row = row.duplicate(true)
		row["email"] = email
	_apply_profile_dict(row)
	_save_local_cache(get_profile_dict())
	is_ready_online = true
	print("ProfileManager: Google hisobi muvaffaqiyatli ulandi! Name: ", username, " Email: ", email, " Tag: ", player_tag)
	sync_save_to_cloud()
	profile_updated.emit(get_profile_dict())
	google_login_finished.emit(true, "")

func _get_google_fallback_query_url(p_id: String) -> String:
	return Env.get_supabase_url() + "/rest/v1/profiles?id=eq." + p_id.uri_encode() + "&select=id,player_tag,username,avatar_url,auth_provider,total_stars,highest_level,save_data"

func _fetch_google_profile_by_id(p_id: String) -> void:
	if not http_google_fallback or p_id.is_empty():
		if not _pending_google_rpc_profile.is_empty():
			var rpc_row := _pending_google_rpc_profile.duplicate(true)
			_pending_google_rpc_profile.clear()
			_finish_google_profile_apply(rpc_row)
		else:
			google_login_finished.emit(false, _pending_google_rpc_error if not _pending_google_rpc_error.is_empty() else "Serverga ulanishda xatolik")
		return
	if http_google_fallback.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		http_google_fallback.cancel_request()
	var url := _get_google_fallback_query_url(p_id)
	var anon_key: String = Env.get_supabase_anon_key()
	var headers := [
		"apikey: " + anon_key,
		"Authorization: Bearer " + anon_key
	]
	var err := http_google_fallback.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		if not _pending_google_rpc_profile.is_empty():
			var rpc_row := _pending_google_rpc_profile.duplicate(true)
			_pending_google_rpc_profile.clear()
			_finish_google_profile_apply(rpc_row)
		else:
			google_login_finished.emit(false, _pending_google_rpc_error if not _pending_google_rpc_error.is_empty() else "Serverga ulanishda xatolik")

func _on_google_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var txt := body.get_string_from_utf8()
	print("ProfileManager: Google javob keldi (HTTP %d)" % response_code)
	if response_code == 200:
		var parsed = JSON.parse_string(txt)
		if parsed is Dictionary and parsed.has("id"):
			if _has_non_empty_save_data(parsed):
				_pending_google_rpc_profile.clear()
				_finish_google_profile_apply(parsed)
				return
			# RPC returned a row missing save_data -> safe public-column GET by id (never queries private email column)
			_pending_google_rpc_profile = parsed
			_pending_google_rpc_error = ""
			_fetch_google_profile_by_id(str(parsed.get("id", "")))
			return
			
	print("ProfileManager: Google RPC xatolik: ", txt)
	_pending_google_rpc_profile.clear()
	_pending_google_rpc_error = "Serverga ulanishda xatolik (HTTP %d)" % response_code
	google_login_finished.emit(false, _pending_google_rpc_error)

func _on_google_fallback_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code == 200:
		var txt := body.get_string_from_utf8()
		var parsed = JSON.parse_string(txt)
		if parsed is Array and not parsed.is_empty():
			var best_row: Dictionary = {}
			var best_stars: int = -1
			for item in parsed:
				if item is Dictionary and item.has("id"):
					var s: int = int(item.get("total_stars", 0))
					var has_sd := _has_non_empty_save_data(item)
					var score: int = s * 2 + (1 if has_sd else 0)
					if best_row.is_empty() or score > best_stars:
						best_stars = score
						best_row = item
			if not best_row.is_empty():
				_pending_google_rpc_profile.clear()
				_pending_google_rpc_error = ""
				_finish_google_profile_apply(best_row)
				return

	if not _pending_google_rpc_profile.is_empty():
		var rpc_row := _pending_google_rpc_profile.duplicate(true)
		_pending_google_rpc_profile.clear()
		_finish_google_profile_apply(rpc_row)
		return

	var err_msg := _pending_google_rpc_error if not _pending_google_rpc_error.is_empty() else ("Serverga ulanishda xatolik (HTTP %d)" % response_code)
	_pending_google_rpc_error = ""
	google_login_finished.emit(false, err_msg)

func logout_to_guest() -> void:
	_cloud_sync_pending = false
	_last_cloud_stars = 0
	_pending_google_rpc_profile.clear()
	_pending_google_rpc_error = ""
	if http_google and http_google.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		http_google.cancel_request()
	if http_google_fallback and http_google_fallback.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		http_google_fallback.cancel_request()
	if http_cloud and http_cloud.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		http_cloud.cancel_request()

	auth_provider = "guest"
	email = ""
	username = "Player"
	avatar_index = 1
	has_chosen_auth = false
	is_ready_online = false

	# Yangi toza mehmon sessiyasi yaratish (Google hisobi bilan aralashib ketmasligi uchun)
	randomize()
	device_id = "dev_%d_%08x_%08x" % [
		Time.get_unix_time_from_system(),
		randi(),
		randi()
	]
	var f := FileAccess.open(DEVICE_ID_PATH, FileAccess.WRITE)
	if f:
		f.store_string(device_id)
		f.close()

	player_id = ""
	player_tag = "WW-" + str(randi_range(1000, 9999))

	var save_sys = get_node_or_null("/root/SaveManager")
	if save_sys and save_sys.has_method("reset_progress"):
		save_sys.reset_progress()

	_save_local_cache(get_profile_dict())
	_update_corner_id_text()
	profile_updated.emit(get_profile_dict())

func save_profile() -> void:
	_save_local_cache(get_profile_dict())
	profile_updated.emit(get_profile_dict())

# -------------------------------------------------------------
# Bulutli Yutuqlar Sinxronizatsiyasi (Cloud Save)
# -------------------------------------------------------------
func sync_save_to_cloud() -> void:
	if auth_provider != "google" or email.is_empty():
		return
	if not is_ready_online or player_id.is_empty():
		return
	if not http_cloud:
		return
	if http_cloud.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_cloud_sync_pending = true
		return
	_cloud_sync_pending = false
		
	var save_sys = get_node_or_null("/root/SaveManager")
	if not save_sys or not save_sys.has_method("get_save_payload"):
		return
		
	var payload_dict: Dictionary = save_sys.get_save_payload()
	var total_stars: int = save_sys.get_total_stars()
	var highest_lvl: int = save_sys.get_highest_unlocked_level()
	var l_stars_raw = payload_dict.get("level_stars", {})
	var is_local_empty := total_stars == 0 and (not (l_stars_raw is Dictionary) or (l_stars_raw as Dictionary).is_empty())
	if is_local_empty and _last_cloud_stars > 0:
		print("ProfileManager: Bo'sh lokal saqlash bulutdagi yutuqlarni (%d yulduz) o'chirib yuborishining oldi olindi!" % _last_cloud_stars)
		return
	if total_stars > _last_cloud_stars:
		_last_cloud_stars = total_stars
	
	var url: String = Env.get_supabase_url() + "/rest/v1/rpc/sync_cloud_save"
	var anon_key: String = Env.get_supabase_anon_key()
	var headers := [
		"apikey: " + anon_key,
		"Authorization: Bearer " + anon_key,
		"Content-Type: application/json"
	]
	var body := JSON.stringify({
		"p_player_id": player_id,
		"p_save_data": payload_dict,
		"p_total_stars": total_stars,
		"p_highest_level": highest_lvl
	})
	http_cloud.request(url, headers, HTTPClient.METHOD_POST, body)

func _on_cloud_completed(_result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if response_code in [200, 204]:
		print("ProfileManager: Yutuqlar bulutga muvaffaqiyatli saqlandi!")
	if _cloud_sync_pending:
		_cloud_sync_pending = false
		sync_save_to_cloud()

func get_known_google_accounts() -> Array:
	var accounts: Array = []
	if FileAccess.file_exists(GOOGLE_ACCOUNTS_PATH):
		var f := FileAccess.open(GOOGLE_ACCOUNTS_PATH, FileAccess.READ)
		if f:
			var txt := f.get_as_text()
			f.close()
			var parsed = JSON.parse_string(txt)
			if parsed is Array:
				accounts = parsed

	# Joriy hisobni ro'yxatda aks ettirish (foydalanuvchi ma'lumotlari uchun)
	if not email.is_empty() and email.contains("@"):
		var found_saved := false
		for acc in accounts:
			if acc is Dictionary and acc.get("email", "").to_lower() == email.to_lower():
				found_saved = true
				break
		if not found_saved:
			accounts.append({
				"email": email,
				"name": username if not username.is_empty() else "Google Player",
				"avatar": "av_" + str(avatar_index)
			})
			
	return accounts

func add_known_google_account(acc_email: String, acc_name: String = "") -> void:
	if acc_email.is_empty():
		return
	var clean_email := acc_email.strip_edges().to_lower()
	var accounts := get_known_google_accounts()
	
	for i in range(accounts.size() - 1, -1, -1):
		var item = accounts[i]
		if item is Dictionary and item.get("email", "").to_lower() == clean_email:
			accounts.remove_at(i)
			
	var display := acc_name if not acc_name.is_empty() else clean_email.split("@")[0].capitalize()
	accounts.insert(0, {
		"email": clean_email,
		"name": display,
		"avatar": "av_" + str(avatar_index)
	})
	
	if accounts.size() > 5:
		accounts.resize(5)
		
	var f := FileAccess.open(GOOGLE_ACCOUNTS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(accounts))
		f.close()

# -------------------------------------------------------------
# Profil tahrirlash (Ism va Avatar)
# -------------------------------------------------------------
func update_profile(new_name: String, new_avatar_idx: int) -> void:
	username = new_name.strip_edges()
	avatar_index = new_avatar_idx
	var av_url := "av_" + str(avatar_index)
	
	var cur := get_profile_dict()
	_save_local_cache(cur)
	profile_updated.emit(cur)
	
	if is_ready_online and not player_id.is_empty():
		var url: String = Env.get_supabase_url() + "/rest/v1/rpc/update_player_profile"
		var anon_key: String = Env.get_supabase_anon_key()
		var headers := [
			"apikey: " + anon_key,
			"Authorization: Bearer " + anon_key,
			"Content-Type: application/json"
		]
		var payload := JSON.stringify({
			"p_player_id": player_id,
			"p_username": username,
			"p_avatar_url": av_url
		})
		http_update.request(url, headers, HTTPClient.METHOD_POST, payload)

func _on_update_completed(_result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if response_code in [200, 204]:
		print("ProfileManager: Profil Supabase'da yangilandi!")

func _write_json_atomic(path: String, text: String) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f:
		return
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))

func _save_local_cache(data: Dictionary) -> void:
	_write_json_atomic(PROFILE_CACHE_PATH, JSON.stringify(data))

# -------------------------------------------------------------
# Do'stlar va So'nggi Raqiblar (Quick Friends System)
# -------------------------------------------------------------
func _load_saved_friends() -> void:
	if FileAccess.file_exists(FRIENDS_CACHE_PATH):
		var f := FileAccess.open(FRIENDS_CACHE_PATH, FileAccess.READ)
		if f:
			var txt := f.get_as_text()
			f.close()
			var parsed = JSON.parse_string(txt)
			if parsed is Array:
				saved_friends = parsed

func save_friends_cache() -> void:
	_write_json_atomic(FRIENDS_CACHE_PATH, JSON.stringify(saved_friends))

func add_recent_friend(tag: String, friend_name: String = "", av_url: String = "") -> void:
	var clean_tag := tag.strip_edges().to_upper()
	if clean_tag.is_empty() or clean_tag == player_tag:
		return
	for i in range(saved_friends.size() - 1, -1, -1):
		var item = saved_friends[i]
		if item is Dictionary and item.get("player_tag", "") == clean_tag:
			saved_friends.remove_at(i)
	saved_friends.insert(0, {
		"player_tag": clean_tag,
		"username": friend_name if not friend_name.is_empty() else clean_tag,
		"avatar_url": av_url
	})
	if saved_friends.size() > 12:
		saved_friends.resize(12)
	save_friends_cache()

func get_saved_friends() -> Array:
	return saved_friends

func is_friend(tag_or_id: String) -> bool:
	var key := tag_or_id.strip_edges().to_upper()
	if key.is_empty():
		return false
	for item in saved_friends:
		if item is Dictionary:
			var f_tag := str(item.get("player_tag", "")).strip_edges().to_upper()
			var f_id := str(item.get("id", "")).strip_edges().to_upper()
			if key == f_tag or (not f_id.is_empty() and key == f_id):
				return true
	return false

# -------------------------------------------------------------
# Doimiy Pastki O'ng Burchakdagi Player ID (Hamma sahifada)
# -------------------------------------------------------------
func _setup_corner_id_overlay() -> void:
	id_overlay = CanvasLayer.new()
	id_overlay.name = "PersistentIDOverlay"
	id_overlay.layer = 125
	add_child(id_overlay)
	
	id_corner_lbl = Label.new()
	id_corner_lbl.name = "CornerPlayerIDLabel"
	id_corner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	id_corner_lbl.anchors_preset = Control.PRESET_BOTTOM_RIGHT
	id_corner_lbl.anchor_left = 1.0
	id_corner_lbl.anchor_top = 1.0
	id_corner_lbl.anchor_right = 1.0
	id_corner_lbl.anchor_bottom = 1.0
	id_corner_lbl.offset_left = -110.0
	id_corner_lbl.offset_top = -26.0
	id_corner_lbl.offset_right = -12.0
	id_corner_lbl.offset_bottom = -8.0
	id_corner_lbl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	id_corner_lbl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	id_corner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	id_corner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	id_corner_lbl.add_theme_font_size_override("font_size", 10)
	id_corner_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85, 0.40))
	
	_update_corner_id_text()
	id_overlay.add_child(id_corner_lbl)

func _update_corner_id_text() -> void:
	if id_corner_lbl:
		id_corner_lbl.text = player_tag
