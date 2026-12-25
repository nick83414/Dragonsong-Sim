extends CanvasLayer

const VERSION = "8.15"
const FEED = "https://raw.githubusercontent.com/nick83414/Dragonsong-Sim/zh-tw-download/"
const LAUNCHER = "Play-DSR-TUUFLESS.exe"
const LIMIT = 96*1024*1024
var launcher = OS.get_environment("DSR_TW_LAUNCHER")
var button = Button.new()
var dialog = ConfirmationDialog.new()
var request = HTTPRequest.new()
var offer = {}
var worker = -1
var archive = ""
var manual = false

func _ready():
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	button.offset_left = 94
	button.offset_right = 246
	button.offset_top = 7
	button.offset_bottom = 42
	button.focus_mode = Control.FOCUS_NONE
	button.text = "V%s　檢查更新"%VERSION
	button.pressed.connect(check.bind(true))
	add_child(dialog)
	dialog.title = "絕龍詩模擬器　更新"
	dialog.cancel_button_text = "稍後"
	dialog.confirmed.connect(accept_update)
	add_child(request)
	request.max_redirects = 0
	request.request_completed.connect(completed)
	if DisplayServer.get_name()!="headless":
		check(false)

func check(clicked):
	if button.disabled:
		return
	manual = clicked
	offer.clear()
	button.disabled = true
	button.text = "檢查更新中…"
	request.download_file = ""
	request.timeout = 6
	request.body_size_limit = 16384
	if request.request(FEED+"latest.json")!=OK:
		finish("檢查失敗")

func rank_version(v):
	if not v is String:
		return -1
	var parts = v.split(".")
	if parts.size()<2 or parts.size()>3:
		return -1
	var value = 0
	for part in parts:
		if part.length()>4 or not part.is_valid_int() or part.begins_with("-") or part.begins_with("+"):
			return -1
		value = value*10000+int(part)
	return value*10000 if parts.size()==2 else value

# Direct game launches lack the path supplied by the launcher.
# Only run a parent executable matching the published release history.
var discovered_hash = ""
func locate_launcher(game_dir,info):
	if launcher!="" and discovered_hash=="" and FileAccess.file_exists(launcher):
		return true
	launcher = ""
	discovered_hash = ""
	var candidate = game_dir.get_base_dir().path_join(LAUNCHER)
	if not FileAccess.file_exists(candidate):
		return true
	var hashes = info.get("LauncherHashes",[])
	var digest = FileAccess.get_sha256(candidate)
	if not hashes is Array or digest.is_empty() or digest not in hashes:
		return false
	launcher = candidate
	discovered_hash = digest
	return true

func launcher_ready():
	return FileAccess.file_exists(launcher) and (discovered_hash=="" or FileAccess.get_sha256(launcher)==discovered_hash)

func valid_offer(info):
	if not info is Dictionary or rank_version(info.get("Version"))<0:
		return false
	var amount = info.get("Bytes")
	if typeof(amount) not in [TYPE_INT,TYPE_FLOAT] or amount<=0 or amount>LIMIT or amount!=int(amount):
		return false
	var hash_value = info.get("ZipSHA256")
	return hash_value is String and hash_value.length()==64 and hash_value.is_valid_hex_number() and info.get("Notes") is String and info.Notes.length()<=2400

func finish(status):
	if archive!="":
		DirAccess.remove_absolute(archive)
		archive = ""
	worker = -1
	button.disabled = false
	button.text = "V%s　%s"%[VERSION,status]
	button.tooltip_text = "點擊重新檢查 GitHub 更新"

func completed(result,status,_headers,body):
	if result!=HTTPRequest.RESULT_SUCCESS or status!=200:
		finish("下載失敗" if archive!="" else "檢查失敗")
		return
	if archive!="":
		if FileAccess.get_sha256(archive)!=offer.ZipSHA256:
			finish("驗證失敗")
			return
		if get_parent().room.active():
			finish("請先離房")
			return
		if not launcher_ready():
			finish("啟動器已變更，請重新檢查")
			return
		worker = OS.create_process(launcher,["--apply",offer.Version,offer.ZipSHA256])
		if worker<0:
			finish("安裝失敗")
		else:
			button.text = "驗證及安裝中…"
		return
	var info = JSON.parse_string(body.get_string_from_utf8())
	if not valid_offer(info):
		finish("版本資料錯誤")
		return
	if rank_version(info.Version)<=rank_version(VERSION):
		finish("已是最新版" if manual else "檢查更新")
		return
	offer = info
	button.disabled = false
	button.text = "更新至 V"+info.Version
	button.tooltip_text = info.Notes
	if get_parent().room.active():
		button.tooltip_text = "離開房間後可更新"
		if manual:
			button.text = "請先離房更新"
		return
	if not locate_launcher(OS.get_executable_path().get_base_dir(),info):
		finish("啟動器驗證失敗")
		return
	if launcher=="" and not manual:
		return
	dialog.dialog_text = "V%s → V%s\n\n%s"%[VERSION,info.Version,info.Notes]
	dialog.ok_button_text = "更新並重啟"
	if launcher=="":
		dialog.dialog_text += "\n\n上層資料夾找不到 Play-DSR-TUUFLESS.exe，請放回原位或下載啟動器。"
		dialog.ok_button_text = "下載啟動器"
	else:
		dialog.dialog_text += "\n\n下載 %.1f MiB，完成後將重啟練習。"%(info.Bytes/1048576.0)
	dialog.popup_centered()

func accept_update():
	if button.disabled or offer.is_empty():
		return
	if launcher=="":
		OS.shell_open(FEED+LAUNCHER)
		return
	if get_parent().room.active():
		finish("請先離房")
		return
	button.disabled = true
	button.text = "下載更新 0%"
	archive = launcher.get_base_dir().path_join(".dsr-"+offer.ZipSHA256+".zip")
	request.download_file = archive
	request.timeout = 300
	request.body_size_limit = int(offer.Bytes)
	if request.request(FEED+"DSR-ZH-Windows.zip?sha256="+offer.ZipSHA256)!=OK:
		finish("下載失敗")

func _process(_delta):
	if archive=="":
		return
	if worker<0:
		button.text = "下載更新 %d%%"%clampi(int(100.0*request.get_downloaded_bytes()/offer.Bytes),0,100)
	elif not OS.is_process_running(worker):
		var success = OS.get_process_exit_code(worker)==0
		finish("已安裝" if success else "安裝失敗")
		if success and not get_parent().room.active():
			if launcher_ready() and OS.create_process(launcher,[])>0:
				get_tree().quit()
			else:
				button.text = "請重開啟動器"
