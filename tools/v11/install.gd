extends Node

# Only the tested, unmodified WCGH v1.1 Windows release uses this directory.
const BASE_HASH = "adc47de1e02d6eff6d8b0cdb03662e416180ccf1561d9c4309898cba09c051ae"
const MODS = ["pad", "updater", "room", "world", "drill", "overlay", "first", "second", "flames", "tuufless", "mechanics_zh_tw"]
var folder := OS.get_executable_path().get_base_dir()


func _ready() -> void:
	var error := install()
	if not error.is_empty():
		printerr(error)
		if DisplayServer.get_name() != "headless":
			OS.alert(error, "DSR TW")
	get_tree().quit(0 if error.is_empty() else 1)


func install() -> String:
	var src := folder.path_join("dsr-sim.pck")
	var dest := folder.path_join("dsr-sim-TW.pck")
	if FileAccess.file_exists(dest):
		return "請先移走現有的 dsr-sim-TW.pck。"
	if FileAccess.get_sha256(src) != BASE_HASH:
		return "需要原作者 v1.1 的 dsr-sim.pck，原檔未變更。"
	var input := FileAccess.open(src, FileAccess.READ)
	input.seek(24)
	var base := input.get_64()
	var directory := input.get_64()
	input.seek(directory)
	var count := input.get_32()
	var index := input.get_buffer(input.get_length() - input.get_position())
	var cursor := 0
	var config_offset := -1
	# In PCK v4 each index record stores a padded path, offset, size, MD5 and flags.
	for i in count:
		var length := index.decode_u32(cursor)
		cursor += 4
		if index.slice(cursor, cursor + length).get_string_from_utf8() == "project.binary":
			config_offset = cursor + length
		cursor += length + 36
	if config_offset < 0 or cursor != index.size():
		return "無法讀取原版索引。"
	input.seek(base + index.decode_u64(config_offset))
	var cfg := input.get_buffer(index.decode_u64(config_offset + 8))
	var settings := StreamPeerBuffer.new()
	settings.data_array = cfg
	settings.seek(4)
	var properties := settings.get_u32()
	settings.seek(4)
	settings.put_u32(properties + 1)
	for i in properties:
		var key := settings.get_utf8_string(settings.get_u32())
		var size := settings.get_u32()
		if key == "application/config/custom_user_dir_name":
			var new_value := var_to_bytes("DSR-TW-v4")
			if new_value.size() != size:
				return "設定格式不相容。"
			settings.put_data(new_value)
		else:
			settings.seek(settings.get_position() + size)
	settings.put_utf8_string("autoload/DragonTW")
	settings.put_var("*res://tw/overlay.gd")
	var additions := {"project.binary": settings.data_array}
	additions["tw/DSR_P2a_Arena.png"] = FileAccess.get_file_as_bytes("res://tw/DSR_P2a_Arena.png")
	for mod in MODS:
		var path: String = "tw/" + mod + ".gd"
		additions[path] = FileAccess.get_file_as_bytes("res://" + path)
	var temp := dest + ".tmp-" + str(Time.get_ticks_usec())
	var output := FileAccess.open(temp, FileAccess.WRITE)
	if output == null:
		return "無法在遊戲資料夾建立檔案。"
	input.seek(0)
	while input.get_position() < directory:
		var chunk := input.get_buffer(mini(4194304, directory - input.get_position()))
		if chunk.is_empty() or not output.store_buffer(chunk):
			return "複製失敗，請檢查可用空間。"
	for name in additions:
		var data: PackedByteArray = additions[name]
		var offset := output.get_position() - base
		if not output.store_buffer(data):
			return "寫入補丁失敗。"
		output.store_buffer(PackedByteArray([0,0,0]).slice(0, (4 - data.size() % 4) % 4))
		var record := StreamPeerBuffer.new()
		if name != "project.binary":
			var path: PackedByteArray = name.to_utf8_buffer()
			path.resize((path.size() + 4) & ~3)
			record.put_u32(path.size())
			record.put_data(path)
		var digest := HashingContext.new()
		digest.start(HashingContext.HASH_MD5)
		digest.update(data)
		record.put_u64(offset)
		record.put_u64(data.size())
		record.put_data(digest.finish())
		record.put_u32(0)
		if name == "project.binary":
			for i in 36:
				index[config_offset + i] = record.data_array[i]
		else:
			index.append_array(record.data_array)
	var new_directory := output.get_position()
	output.store_32(count + additions.size() - 1)
	if not output.store_buffer(index):
		return "寫入索引失敗。"
	output.seek(32)
	output.store_64(new_directory)
	output.close()
	if DirAccess.rename_absolute(temp, dest) != OK:
		return "無法儲存繁中版。"
	return ""
