extends Node

const MENU = "res://tw/scenes/encounters/dsr/main_menu.tscn"


func fail(message: String) -> void:
	printerr(message)
	if DisplayServer.get_name() != "headless":
		OS.alert(message, "DSR - TUUFLESS")
	get_tree().quit(1)


func _ready() -> void:
	var folder := OS.get_executable_path().get_base_dir()
	var required := FileAccess.get_file_as_string("res://tw/menu_assets.txt").split("\n", false)
	# v1.0.7 uses an underscore. v1.1 uses a hyphen and a new asset layout.
	for filename in ["dsr_sim.pck", "dsr-sim.pck"]:
		var path := folder.path_join(filename)
		if not FileAccess.file_exists(path) or not ProjectSettings.load_resource_pack(path, false):
			continue
		var missing := PackedStringArray()
		for resource in required:
			if not ResourceLoader.exists(resource):
				missing.append(resource)
		if missing.is_empty():
			print("DSR zh-TW: ", filename)
			call_deferred("open_menu")
			return
		printerr(filename, " missing: ", missing)
		break
	fail("找不到相容的 v1.0.7 素材。請執行 Get-Assets.bat，或將原作者 v1.0.7 的 dsr_sim.pck（底線）放在遊戲資料夾。請保留 dsr-sim.pck（連字號）。")


func open_menu() -> void:
	if get_tree().change_scene_to_file(MENU) != OK:
		fail("主選單載入失敗，請查看 %APPDATA%\\DSR Sim zh-TW\\logs\\godot.log。")
