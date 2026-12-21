# Run against a local V4 build in an isolated XDG_DATA_HOME.
extends SceneTree

func _initialize() -> void:
	call_deferred("check")


func check() -> void:
	root.get_node("Global").encounter = 1
	var ui = root.get_node("DragonTW")
	var dsr = root.get_node("DsrSavedVariables")
	for path in ["p3/p3_lc_main","p5/wrath/p5_wrath_main","p5/death/p5_death_main","p6/p6_main","p7/p7_main"]:
		change_scene_to_file("res://scenes/dsr/" + path + ".tscn")
		await scene_changed
		await process_frame
		assert(current_scene.find_children("HealthBar", "", true, false).size() == 8)
		assert(ui.marker_button.global_position.x < 100 and ui.marker_button.global_position.y > 750)
		assert(ui.strategy_button.global_position.x > 1200 and ui.strategy_button.global_position.y < 120)
		assert(ui.strategy_button.get_parent().get_child_count() == 1)
		assert(ui.marker_button.get_parent().get_child(0).text == "場標")
		var failures = current_scene.find_child("FailList")
		for pair in [
			["Player was hit by Exaflare.", "你被「百京核爆」擊中。"],
			["Tank 1 (Bot) hit deathwall.", "MT 主坦（電腦）碰到場地邊界。"],
			["Not enough targets hit by Tower Soak (down).", "踩塔（下箭頭）命中人數不足。"],
			["Player failed to cleanse Doom.", "你未解除死亡宣告。"],
			["Player 未拉長連線。", "你未拉長連線。"]
		]:
			failures.add_fail(pair[0])
			assert(failures.find_child("VBoxContainer").get_child(-1).text == pair[1])
		if path.begins_with("p3"):
			for i in 6:
				ui.marker_button.item_selected.emit(i)
				assert(ui.markers == i)
			for i in [1,2,0,3,4]:
				ui.strategy_button.item_selected.emit(i)
				await scene_changed
				assert(ui.strategy == i and ui.markers == 5)
		var wm = current_scene.find_child("WaymarkController")
		assert(is_equal_approx(wm.wm_scene.get_child(0).position.length(), 26.0))
		if path.contains("death"):
			assert(dsr.save_data.p5.lineup == ["t1","t2","h1","h2","m1","m2","r1","r2"])
		if path.begins_with("p6"):
			assert(current_scene.find_child("Wyrm1").get_script().resource_path == "res://tw/first.gd")
			await create_timer(12).timeout
	print("PASS: V4")
	quit()
