extends SceneTree
func _initialize():call_deferred("check")
func check():
	root.get_node("Global").encounter=1
	var ui=root.get_node("DragonTW")
	ui.training=0
	change_scene_to_file("res://scenes/dsr/p3/p3_lc_main.tscn")
	await scene_changed
	await process_frame
	var w=current_scene.get_node("Practice3D")
	assert(FileAccess.get_sha256(w.P2_MAP)=="56e84dc02e56c93a14d91fc10c8a42ce3c8d613d0e5b893ef71c9d4879c617c7")
	assert(w.floor_plane.mesh.size==Vector2(75,75))
	assert(w.floor_plane.position==Vector3(0,0.09,0))
	assert(w.floor_plane.material_override.albedo_texture.get_width()==4096)
	print("PASS built-in P2 map")
	var sample=Image.create(256,256,false,Image.FORMAT_RGB8)
	sample.fill(Color.BLUE)
	sample.save_png("user://test.png")
	root.files_dropped.emit(PackedStringArray([ProjectSettings.globalize_path("user://test.png")]))
	assert(w.floor_plane.material_override.albedo_texture.get_width()==256)
	ui.remove_meta("p2_floor")
	reload_current_scene()
	await scene_changed
	await process_frame
	w=current_scene.get_node("Practice3D")
	assert(w.floor_plane.material_override.albedo_texture.get_width()==256)
	ui.switch_phase(6)
	await scene_changed
	await process_frame
	assert(not current_scene.get_node("Practice3D").floor_plane)
	print("PASS drop, persistent override, P4 unchanged")
	quit()
