extends SceneTree
func _initialize():call_deferred("check")
func check():
	var u=root.get_node("DragonTW/Updater")
	var args=OS.get_cmdline_user_args()
	var info=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	info.Version="8.15"
	u.manual=true
	u.completed(0,200,[],JSON.stringify(info).to_utf8_buffer())
	match args[1]:
		"valid":assert(u.dialog.visible and u.dialog.ok_button_text=="更新並重啟" and u.launcher_ready())
		"missing":assert(u.dialog.visible and u.dialog.ok_button_text=="下載啟動器")
		"invalid":assert(not u.dialog.visible and u.launcher=="" and "驗證失敗" in u.button.text)
	print("PASS direct ",args[1])
	quit()
