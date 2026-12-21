extends Node

const SAVE := "user://tw_selection.cfg"
const MenuLayout = preload("res://tw/drill.gd")
const STRATS := ["APD / NAUR", "LPDU", "Twintails", "TUUFLESS", "TUUFLESS 中文版"]
const MARKS := ["NAUR", "LPDU", "NAUR（P3 翻轉）", "自訂場標 1", "自訂場標 2", "TUUFLESS"]
const INNER := {
	"wm_a": Vector2(100,87), "wm_b": Vector2(113,100),
	"wm_c": Vector2(100,113), "wm_d": Vector2(87,100),
	"wm_1": Vector2(109.192,90.807), "wm_2": Vector2(109.192,109.192),
	"wm_3": Vector2(90.807,109.192), "wm_4": Vector2(90.807,90.807)
}
const ROUTES := {"Wyrm1":"first", "Wyrm2":"second", "Wroth":"flames"}
const Mechanics = preload("res://tw/mechanics_zh_tw.gd")
const FAILURES := {
	"Player looked at Eye Gaze":"你看向了龍眼。",
	"Player looked at Thordan Gaze":"你看向了教皇。",
	"Player failed to cleanse Doom":"你未解除死亡宣告。",
	"Player moved during Pyretic":"你在高熱期間移動了。",
	"Player was too far for chain snapshot":"鎖鏈判定時，你離隊友太遠了。",
	"Tether did not break":"連線未拉斷。"
}
const TEXT := {
	"Fail List":"失誤紀錄",
	"P3 - Limit Cut":"P3 墮天龍炎衝", "P5 - Wrath":"P5 風槍", "P5 - Death":"P5 死刻",
	"P6 - Double Dragon":"P6 聖邪雙龍", "P7 - Exaflares":"P7 百京核爆劍",
	"Tank 1":"MT 主坦", "Tank 2":"ST 副坦", "Healer 1":"H1 補師", "Healer 2":"H2 補師",
	"Melee 1":"D1 近戰", "Melee 2":"D2 近戰", "Ranged 1":"D3 物遠", "Ranged 2":"D4 法系",
	"Phys Ranged":"D3 物遠", "Caster":"D4 法系", "You":"你", "FULL PARTY":"小隊",
	"Reset":"重置", "Spectate Mode":"觀戰模式", "Starting Point":"起始機制",
	"Wyrmsbreath 1":"第一次冰火線","Wyrmsbreath 2":"第二次冰火線",
	"Wings 1":"第一次神聖之翼","Wings 2":"第二次神聖之翼",
	"Import Waymarks":"匯入場標", "Slot":"欄位", "Custom 1":"自訂場標 1", "Custom 2":"自訂場標 2",
	"Controls":"操作設定", "Close":"關閉", "Move UI":"移動介面", "Mouse Sensitivity":"滑鼠靈敏度",
	"P6 Config":"雙龍設定", "First Vow Target":"首次中毒職位", "Wroth Markers":"邪念之炎標記",
	"Wroth Spread":"邪念之炎站位", "Wyrmbreath 1":"第一次冰火線", "Wyrmbreath 2":"第二次冰火線",
	"P5 DotH Config":"死刻設定", "P5 WotH Config":"風槍設定", "Playstation Positions":"圖形站位",
	"Force Rare Pattern (4/4)":"固定罕見組合（4/4）", "Force Puddles":"必定點名放圈",
	"DotH Lineup (L -> R)":"死刻排序（左至右）", "X Sensitivity":"水平靈敏度", "Y Sensitivity":"垂直靈敏度",
	"Arm's Length":"防擊退", "En Avant (Dash)":"前衝", "Save":"儲存", "Clear":"清除",
	"Controller Options:":"控制器設定", "Invert Y":"反轉 Y 軸", "Sprint":"疾跑",
	"Random":"隨機", "Up":"向上", "Circle":"圓圈", "Down":"向下", "None":"無",
	"Healers Anchor":"補師固定", "Ranged Anchor":"遠程固定", "G1 Anchor (NA/EU)":"一隊固定",
	"Auto Markers":"自動標記", "Manual":"手動", "Static":"固定", "Static (NA/EU)":"固定（歐美）",
	"Facing Middle":"面向場中", "5N-1S (NA/EU)":"北五南一", "Dooms Anchor (NA/EU)":"死宣固定",
	"Static Positions":"固定站位", "Easthogg (LPDU)":"面東放塔", "Westhogg (NAUR)":"面西放塔",
	"P3 Limit Cut Config":"P3 墮天龍炎衝設定", "Arrows Facing":"放塔方向", "In-Line RNG":"跳躍順序",
	"Arrow RNG":"箭頭方向", "Mitigation Check":"減傷檢查", "Paused.\nPress 'p' to unpause.":"暫停中，按 P 繼續"
}
var room
var pad
var angle_index := 3 # 隨機
var training := -1
const BASE_SCENES = ["p3/p3_lc_main","p5/wrath/p5_wrath_main","p5/death/p5_death_main","p6/p6_main","p7/p7_main"]
var cfg := ConfigFile.new()
var strategy := 0
var markers := 0
var native_menu
var marker_button: OptionButton
var strategy_button: OptionButton


func _ready() -> void:
	cfg.load(SAVE)
	strategy = clampi(cfg.get_value("ui", "strategy", 0), 0, STRATS.size()-1)
	markers = clampi(cfg.get_value("ui", "markers", 0), 0, MARKS.size()-1)
	var tr_tw := Translation.new()
	tr_tw.locale = "zh_TW"
	for dict in [TEXT, Mechanics.NAMES]:
		for key in dict:
			tr_tw.add_message(key, dict[key])
	TranslationServer.add_translation(tr_tw)
	TranslationServer.set_locale("zh_TW")
	get_tree().node_added.connect(prepare)
	get_tree().scene_changed.connect(attach)
	room = preload("res://tw/room.gd").new()
	room.name = "Room"
	add_child(room)
	var updater = preload("res://tw/updater.gd").new()
	updater.name = "Updater"
	add_child(updater)
	pad = preload("res://tw/pad.gd").new()
	pad.name = "Pad"
	add_child(pad)


func actor_name(actor: String) -> String:
	if actor == "Player":
		return "你"
	var role := actor.trim_suffix(" (Bot)")
	return TEXT.get(role, role) + ("（電腦）" if role != actor else "")


func failure_text(original: String) -> String:
	var msg := original.trim_suffix(".")
	if FAILURES.has(msg):
		return FAILURES[msg]
	for prefix in ["Multiple targets were hit by ", "Not enough targets hit by "]:
		if msg.begins_with(prefix):
			var spell := Mechanics.display(msg.trim_prefix(prefix))
			return spell + ("命中人數過多。" if prefix.begins_with("Multiple") else "命中人數不足。")
	var hit := msg.split(" was hit by ", true, 1)
	if hit.size() == 2:
		return "%s被「%s」擊中。" % [actor_name(hit[0]), Mechanics.display(hit[1])]
	if msg.ends_with(" hit deathwall"):
		return actor_name(msg.trim_suffix(" hit deathwall")) + "碰到場地邊界。"
	if msg.ends_with(" did not stretch tether"):
		return actor_name(msg.trim_suffix(" did not stretch tether")) + "未拉長連線。"
	# Some custom routes already supply the translated reason.
	if msg.ends_with(" 未拉長連線。"):
		return actor_name(msg.trim_suffix(" 未拉長連線。")) + "未拉長連線。"
	return original


func prepare(node: Node) -> void:
	# FailList sets the complete message before inserting each new label.
	if node is Label and node.get_parent() is VBoxContainer and node.find_parent("FailList"):
		node.text = failure_text(node.text)
		if room and room.started and not room.showing_failure:
			room.share_failure(node)
		return
	if node.get_parent() != get_tree().root or not node.scene_file_path.begins_with("res://scenes/dsr/p"):
		return
	room.before_scene(node)
	room.install_hooks(node)
	if strategy < 3:
		return
	var data = DsrSavedVariables.save_data
	var rules = guide_rules()
	for phase in rules:
		data[phase].merge(rules[phase],true)
	if not node.scene_file_path.contains("/p6/"):
		return
	for key in ROUTES:
		if key == "Wroth" and strategy != 4:
			continue
		if room.active():
			continue
		var seq := node.find_child(key)
		if seq == null:
			continue
		# Keep the original animation tracks, signals and exported resource bindings.
		var exports := {}
		for prop in seq.get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.usage & PROPERTY_USAGE_STORAGE:
				exports[prop.name] = seq.get(prop.name)
		var route = load("res://tw/" + ROUTES[key] + ".gd")
		if route != null and route.can_instantiate():
			seq.set_script(route)
			for property in exports:
				seq.set(property, exports[property])


# Keep save and network phase IDs stable while presenting encounter order.
const PHASE_ORDER = [5,0,6,1,2,3,4]
var show_start = DisplayServer.get_name()!="headless" or "--test-start" in OS.get_cmdline_user_args()

func start_menu(scene):
	show_start = false
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	room.show()
	var screen = CanvasLayer.new()
	screen.name = "PhasePicker"
	screen.layer = 19
	add_child(screen)
	var bg = ColorRect.new()
	bg.color = Color("0c1625")
	screen.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	bg.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	center.add_child(box)
	for title in ["絕龍詩模擬器","選擇練習階段"]:
		var label = Label.new()
		label.text = title
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",36 if title=="絕龍詩模擬器" else 20)
		label.modulate = Color("f4d698") if title=="絕龍詩模擬器" else Color("c3d7ec")
		box.add_child(label)
	var movement = OptionButton.new()
	movement.name = "MovementMode"
	movement.add_item("移動模式　現有模式")
	movement.add_item("移動模式　移動時轉身")
	movement.custom_minimum_size = Vector2(390,42)
	movement.add_theme_font_size_override("font_size",19)
	movement.tooltip_text = "移動時轉身會面向移動方向，放開後保留面向。設定只影響本機。"
	box.add_child(movement)
	movement.select(int(cfg.get_value("ui","turn_on_move",false)))
	movement.item_selected.connect(func(index):
		cfg.set_value("ui","turn_on_move",index==1)
		if cfg.save(SAVE)!=OK:
			OS.alert("無法儲存移動模式。"))
	box.move_child(movement,1)
	pad.setup_home(box)
	for id in PHASE_ORDER:
		var button = Button.new()
		button.name = "Phase%d"%id
		button.text = room.PHASES[id]
		button.custom_minimum_size = Vector2(390,52)
		button.add_theme_font_size_override("font_size",21)
		for state in ["normal","hover","focus","pressed"]:
			var style = StyleBoxFlat.new()
			style.bg_color = Color("1a3048") if state=="normal" else Color("265479")
			style.set_corner_radius_all(6)
			style.border_width_left = 4
			style.border_color = Color("548fb5") if state=="normal" else Color("f4d698")
			button.add_theme_stylebox_override(state,style)
		box.add_child(button)
		button.pressed.connect(choose_start.bind(screen,id))
		if id==PHASE_ORDER[0]:
			button.grab_focus()

func choose_start(screen,id):
	if screen.is_queued_for_deletion() or room.peer!=null:
		return
	room.panel.hide()
	screen.queue_free()
	switch_phase(id)

func add_home_button(layer):
	var button=Button.new()
	button.name="ReturnHome"
	button.text="回主選單"
	button.position=Vector2(586,7)
	button.size=Vector2(120,37)
	button.focus_mode=Control.FOCUS_NONE
	layer.add_child(button)
	button.pressed.connect(func():
		if room.peer==null:
			return_home()
			return
		var confirm=ConfirmationDialog.new()
		confirm.title="回主選單"
		confirm.dialog_text="回主選單會關閉房間並中斷所有隊員的連線。" if room.host else "回主選單會離開目前的房間。"
		confirm.ok_button_text="確認"
		confirm.cancel_button_text="取消"
		layer.add_child(confirm)
		confirm.confirmed.connect(return_home)
		confirm.canceled.connect(confirm.queue_free)
		confirm.popup_centered())

func return_home():
	if show_start or has_node("PhasePicker"):return
	show_start=true
	pad.cancel_attacks()
	training=-1
	var connected=room.active()
	if room.peer!=null:room.disconnect_room("已離開房間")
	room.panel.hide()
	room.phase=PHASE_ORDER[0]
	if not connected:
		get_tree().current_scene.save_variables()
		get_tree().reload_current_scene.call_deferred()

func attach() -> void:
	var scene := get_tree().current_scene
	if not scene or not scene.scene_file_path.begins_with("res://scenes/dsr/p"):
		return
	for group in ["cast_bar","target_cast_bar"]:
		for cast in get_tree().get_nodes_in_group(group):
			if scene.is_ancestor_of(cast):
				var panel = cast.get_node_or_null("MarginContainer")
				if panel:
					panel.add_theme_constant_override("margin_left",0)
					panel.size.x = 230
					center_cast(panel)
	if show_start:
		start_menu(scene)
		return
	var picker = get_node_or_null("PhasePicker")
	if picker:
		picker.queue_free()
		room.panel.hide()
	if cfg.get_value("ui","turn_on_move",false):
		var control = scene.find_child("PlayerMovementController",true,false)
		if control:
			control.add_child(TurnOnMove.new())
	native_menu = scene.find_child("WaymarkMenu")
	var layer := CanvasLayer.new()
	layer.name = "QuickSelectTW"
	var seq = scene.find_child("DSRSequenceSelectButton",true,false)
	if seq and seq.item_count == 5:
		seq.clear()
		for id in PHASE_ORDER:
			seq.add_item(room.PHASES[id],id)
		for link in seq.item_selected.get_connections():
			seq.item_selected.disconnect(link.callable)
		seq.item_selected.connect(func(row): switch_phase(PHASE_ORDER[row]))
	if training >= 0 and scene.scene_file_path.ends_with("p3_lc_main.tscn"):
		seq.select(PHASE_ORDER.find(5+training))
		seq.get_node("EncounterConfigButton").hide()
		var world = preload("res://tw/world.gd").new()
		world.name = "Practice3D"
		world.exercise = training
		scene.add_child(world)
	else:
		training = -1
		for i in BASE_SCENES.size():
			if scene.scene_file_path.ends_with(BASE_SCENES[i]+".tscn"):
				Global.selected_sequence_index = i
				DsrSavedVariables.save_data.settings.selected_seq = i
				seq.select(PHASE_ORDER.find(i))
				break
	layer.layer = 3
	scene.add_child(layer)
	strategy_button = dropdown(layer, "", STRATS, strategy, true)
	strategy_button.item_selected.connect(select_strategy)
	if native_menu:
		marker_button = dropdown(layer, "場標", MARKS, markers, false)
		marker_button.item_selected.connect(select_markers)
		for i in 5:
			var slot = native_menu.find_child("ButtonSlot" + str(i + 1))
			if slot:
				slot.pressed.connect(remember_markers.bind(i))
		native_menu.menu_container.visibility_changed.connect(update_visibility)
		update_visibility()
		select_markers(markers)
	if strategy>=3 and training<0:
		lock_guide_controls(scene)
	if training<0 and "/p3/" in scene.scene_file_path:
		setup_dice(scene,layer)
	elif training<0 and "/p5/" in scene.scene_file_path:
		setup_p5(scene,layer)
	room.after_scene(scene,seq)
	add_home_button(layer)
	pad.attach(scene,layer)
	if strategy>=3 and training<0 and "/p3/" in scene.scene_file_path:
		orient_easthogg(scene.find_child("LimitCut"))
	print("TW ", scene.name, " strategy=", strategy, " markers=", markers)


# Rotate the instance only. The original positions dictionary is shared by reloads.
func orient_easthogg(seq):
	var layout = seq.positions.duplicate(true)
	for stage in layout:
		if layout[stage] is Vector3:
			layout[stage] = layout[stage].rotated(Vector3.UP,PI)
			continue
		for group in layout[stage]:
			for slot in layout[stage][group]:
				layout[stage][group][slot] = -layout[stage][group][slot]
	seq.positions = layout
	# The ring is a sibling with its own texture orientation.
	var ring = seq.nidhogg.get_node("../HitboxRing")
	ring.rotate_y(-seq.nidhogg.rotation.y)
	seq.nidhogg.rotation.y = 0.0
	for group in seq.party:
		for slot in seq.party[group]:
			var pc = seq.party[group][slot]
			var spawn = layout.spawn_pos[group][slot]
			pc.position = Vector3(spawn.x,pc.position.y,spawn.y)

func update_visibility() -> void:
	if is_instance_valid(marker_button) and is_instance_valid(native_menu):
		marker_button.get_parent().visible = not native_menu.menu_container.visible


func dropdown(layer: CanvasLayer, title: String, items: Array, selected: int, top: bool) -> OptionButton:
	var panel := HBoxContainer.new()
	panel.name = "Strategy" if top else "Waymarks"
	layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT if top else Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = -236 if top else 12
	panel.offset_top = 64 if top else -88
	panel.offset_right = -45 if top else 238
	panel.offset_bottom = 96 if top else -56
	if not title.is_empty():
		var label := Label.new()
		label.text = title
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_font_size_override("font_size", 18)
		panel.add_child(label)
	var button := OptionButton.new()
	button.name = "Select"
	button.custom_minimum_size = MenuLayout.MENU_SIZE
	button.fit_to_longest_item = false
	button.add_theme_font_size_override("font_size", 15)
	for item in items:
		button.add_item(item)
	button.selected = selected
	panel.add_child(button)
	return button


func persist() -> void:
	if room and room.active() and not room.host:
		return
	cfg.set_value("ui", "strategy", strategy)
	cfg.set_value("ui", "markers", markers)
	if cfg.save(SAVE) != OK:
		OS.alert("無法儲存攻略和場標設定。")


func remember_markers(index: int) -> void:
	markers = index
	marker_button.select(index)
	persist()


func select_markers(index: int) -> void:
	if index < 5:
		native_menu.call("_on_button_slot_%d_pressed" % (index + 1))
	else:
		var controller = native_menu.waymark_controller
		for key in INNER:
			controller.move_waymark(key, controller.convert_coords(INNER[key]))
	remember_markers(index)


# Only route decisions are fixed. Practice RNG remains under native control.
func guide_rules() -> Dictionary:
	var rules = {"p3":{"nidhogg":1},"p5":{"dooms":0},"p6":{"wb_1":0,"wb_2":int(strategy==4)}}
	if strategy==4:
		rules.p5.lineup = preload("res://tw/tuufless.gd").PRIORITY.duplicate()
		rules.p6.merge({"wroth":0,"t_markers":0})
	return rules

func lock_guide_controls(scene):
	var buttons = []
	var path = scene.scene_file_path
	if "/p3/" in path or "/death/" in path:
		buttons.append("StratButton")
		if strategy==4 and "/death/" in path:
			buttons.append("DothLineupButton")
	elif "/p6/" in path:
		buttons = ["WB1Button","WB2Button"]
		if strategy==4:
			buttons.append_array(["WrothSpreadButton","WrothMarkersButton"])
	for key in buttons:
		var b = scene.find_child(key,true,false)
		if not b:
			continue
		b.disabled = true
		b.modulate = Color(0.78,0.78,0.78)
		if key=="DothLineupButton":
			b.text = "死刻排序（依攻略設定）"
			b.tooltip_text = "MT、ST、H1、H2、D1、D2、D3、D4"
		else:
			var label = b.get_parent().find_child("Opt*Label",false,false)
			if label:
				label.text = TEXT.get(label.text,label.text)+"（依攻略設定）"
				label.add_theme_font_size_override("font_size",16)
			b.tooltip_text = "依攻略設定"
			if key=="WB1Button":
				b.set_item_text(b.selected,"TUUFLESS 配對")
				b.tooltip_text = "H1＋D1、H2＋D2、D3＋D4"

func select_strategy(index: int) -> void:
	if strategy == index or (room.active() and not room.host):
		return
	strategy_button.select(index)
	get_tree().current_scene.save_variables()
	var sv = DsrSavedVariables
	var data = sv.save_data
	# Save native settings separately, including the lineup before Chinese mode.
	if strategy<3:
		cfg.set_value("profiles",str(strategy),{"p3":{"nidhogg":data.p3.nidhogg},
			"p5":{"dooms":data.p5.dooms,"lineup":data.p5.lineup.duplicate()},
			"p6":{"wb_1":data.p6.wb_1,"wb_2":data.p6.wb_2,"wroth":data.p6.wroth,"t_markers":data.p6.t_markers}})
	if index==4:
		cfg.set_value("ui","old_lineup",data.p5.lineup.duplicate())
	elif strategy==4:
		sv.on_variable_saved("p5","lineup",cfg.get_value("ui","old_lineup",DsrGlobal.default_lineup).duplicate())
	strategy = index
	persist()
	var preset = sv.defaults[index if index<3 else 1].duplicate(true)
	if index>=3:
		preset.p6.t_markers = 1
		var rules = guide_rules()
		for phase in rules:
			preset[phase].merge(rules[phase],true)
	else:
		preset = cfg.get_value("profiles",str(index),preset).duplicate(true)
	for phase in preset:
		for key in preset[phase]:
			if key not in ["arrow","in_line","first_vow"]:
				sv.on_variable_saved(phase,key,preset[phase][key])
	get_tree().reload_current_scene.call_deferred()

func switch_phase(index: int) -> void:
	var scene := get_tree().current_scene
	scene.save_variables()
	training = index-5 if index>=5 else -1
	var base := 0 if training>=0 else index
	Global.selected_sequence_index = base
	DsrSavedVariables.save_data.settings.selected_seq = base
	get_tree().change_scene_to_file.call_deferred("res://scenes/dsr/"+BASE_SCENES[base]+".tscn")

func center_cast(panel: Control):
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	panel.pivot_offset = panel.size/2
	panel.scale = Vector2(2,2)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

var force_arrow := false

func setup_dice(scene, layer):
	var native = scene.find_child("InLineButton",true,false)
	var arrow = scene.find_child("ArrowButton",true,false)
	if room.active() and not room.host:
		native.disabled = true
		arrow.disabled = true
		return
	var dice = OptionButton.new()
	dice.name = "Dice"
	layer.add_child(dice)
	for text in ["隨機","1 點","2 點","3 點"]:
		dice.add_item("骰子　"+text)
	var number = DsrSavedVariables.save_data.p3.in_line
	native.select(number)
	dice.select(number)
	var toggle = CheckButton.new()
	toggle.name = "ForceArrow"
	layer.add_child(toggle)
	toggle.text = "必定有箭頭"
	toggle.button_pressed = force_arrow
	toggle.tooltip_text = "開啟時本人只會拿到上或下箭頭，關閉時沿用原版方向設定。"
	MenuLayout.place_menu(dice,2)
	toggle.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	toggle.offset_left = dice.offset_left
	toggle.offset_right = dice.offset_right
	toggle.offset_top = 150
	toggle.offset_bottom = 186
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.add_theme_font_size_override("font_size",17)
	toggle.add_theme_constant_override("outline_size",4)
	native.item_selected.connect(func(index): dice.select(index))
	dice.item_selected.connect(func(index):
		native.select(index)
		restart_dice(scene,index))
	toggle.toggled.connect(func(enabled):
		force_arrow = enabled
		restart_dice(scene,native.selected))
	if force_arrow:
		arrow.disabled = true
		arrow.tooltip_text = toggle.tooltip_text
	var lc = scene.find_child("LimitCut")
	var player = scene.get_node("Characters/Player")
	# Change slots before the host sends its assignment, keeping the 3/2/3 split.
	for source in range(1,4):
		var origin = lc.party[lc.lc_key_str[source]]
		if not origin.values().has(player):
			continue
		var target = number if number else source
		var group = lc.party[lc.lc_key_str[target]]
		var slot = origin.find_key(player)
		if target!=source or (force_arrow and slot=="circle"):
			var dest = slot
			if force_arrow or lc.forced_arrow==0:
				dest = ["up","down"].pick_random() if force_arrow else group.keys().pick_random()
			elif not group.has(dest):
				dest = "down"
			var other = group[dest]
			var spawn = player.position
			player.position = other.position
			other.position = spawn
			origin[slot] = other
			group[dest] = player
		if force_arrow or lc.forced_arrow!=0:
			lc.forced_arrow = target
		return

func restart_dice(scene,index):
	scene.save_variables()
	DsrSavedVariables.on_variable_saved("p3","in_line",index)
	if room.active():
		room.reload_host()
	else:
		get_tree().reload_current_scene.call_deferred()

var p5_choice = {"前半":0,"後半":0,"死刻":0}
const WRATH_PRE = ["","t1","t2","def","dive","free"]
const WRATH_POST = ["","l","ap","lh","free"]

func valid_wrath(first,last):
	return first==0 or (last!=2 or first!=5) and (last!=3 or first==5)

func practice_menu(layer,phase_name,choices,row):
	var menu = OptionButton.new()
	menu.name = "P5Post" if phase_name=="後半" else "P5Practice"
	layer.add_child(menu)
	for label in choices:
		menu.add_item(phase_name+" "+label)
	MenuLayout.place_menu(menu,row)
	var choice = p5_choice[phase_name]
	menu.select(choice)
	menu.item_selected.connect(func(index):
		p5_choice[phase_name] = index
		if phase_name=="前半" and not valid_wrath(index,p5_choice["後半"]):
			p5_choice["後半"] = 0
		if room.active():
			room.reload_host()
		else:
			get_tree().reload_current_scene.call_deferred())
	return menu

func setup_p5(scene,layer):
	if room.active() and not room.host:
		return
	var wrath = "/wrath/" in scene.scene_file_path
	var choice = p5_choice["死刻"]
	if wrath:
		practice_menu(layer,"前半",["隨機","連線 1","連線 2","大圈","俯衝","無點名"],2)
		var post = practice_menu(layer,"後半",["隨機","雷","祭壇火 (AP)","液態地獄 (LH)","無點名"],3)
		for i in post.item_count:
			post.set_item_disabled(i,not valid_wrath(p5_choice["前半"],i))
		post.tooltip_text = "祭壇火限前半有點名，液態地獄限前半無點名。改選前半時，不相容的後半會回到隨機。"
		choice = p5_choice["前半"] + p5_choice["後半"]
	else:
		practice_menu(layer,"死刻",["隨機","有死宣","無死宣"],2)
	if choice==0:
		return
	var native = scene.find_child("PuddleCheckButton" if wrath else "RarePatternButton",true,false)
	if native:
		native.disabled = true
		native.tooltip_text = "指定練習優先，選回隨機即可調整。"
	var n = scene.get_node("EncounterController").get_child(0)
	var player = scene.get_node("Characters/Player")
	if wrath:
		assign_wrath(n.party,player,p5_choice["前半"],p5_choice["後半"])
	else:
		var wanted = "doom" if choice==1 else "free"
		if n.party_doom.find_key(player).begins_with(wanted):
			return
		var doomed = []
		for i in range(1,5):
			doomed.append(n.party_doom["doom%d"%i])
		if choice==1:
			doomed[ randi_range(0,3) ] = player
		else:
			doomed[doomed.find(player)] = n.no_dooms.pick_random()
		n.no_dooms.clear()
		var counts = {"doom":0,"free":0}
		for pc in n.party_lineup.values():
			var prefix = "doom" if pc in doomed else "free"
			counts[prefix] += 1
			n.party_doom[prefix+str(counts[prefix])] = pc
			if prefix=="free":
				n.no_dooms.append(pc)
		n.no_dooms.shuffle()

func assign_wrath(party,player,first,last):
	# Keep the native pairing when only one half is specified.
	var group = party.pre if first else party.post
	var slot = WRATH_PRE[first] if first else WRATH_POST[last]
	var candidates = []
	for key in group:
		if key.begins_with(slot):
			candidates.append(group[key])
	var other = candidates.pick_random()
	for half in [party.pre,party.post]:
		var a = half.find_key(player)
		var b = half.find_key(other)
		half[a] = other
		half[b] = player
	if not first or not last:
		return
	# Reserve the requested slot, then place one puddle in each pre group.
	var post = party.post
	var pool = party.pre.values()
	pool.erase(player)
	var reserved = ["","l1","ap","lh","free1"][last]
	post[reserved] = player
	for key in ["ap","lh"]:
		if key==reserved:
			continue
		candidates.clear()
		for pc in pool:
			if party.pre.find_key(pc).begins_with("free") == (key=="lh"):
				candidates.append(pc)
		post[key] = candidates.pick_random()
		pool.erase(post[key])
	pool.shuffle()
	for key in post:
		if key not in [reserved,"ap","lh"]:
			post[key] = pool.pop_back()

# Run after the native controller has applied camera input and velocity.
class TurnOnMove extends Node:
	func _physics_process(_delta):
		var c = get_parent()
		var pc = c.player
		if not c.is_physics_processing() or c.is_frozen or c.spectate_mode or pc.spectate_mode or pc.sliding or not pc.model:
			return
		var axis = Input.get_vector("move_left","move_right","move_forward","move_backward")
		if axis.is_zero_approx():
			return
		var facing = c.twist_pivot.rotation.y + atan2(-axis.x,-axis.y)
		c.target_rotation = facing
		pc.model.rotation.y = facing
		if c.xiv_model:
			c.strafe_left = false
			c.strafe_right = false
			c.running = true
			pc.anim_tree.set("parameters/conditions/strafe_left",false)
			pc.anim_tree.set("parameters/conditions/strafe_right",false)
			pc.anim_tree.set("parameters/conditions/running",true)
		else:
			pc.anim_tree.set("parameters/IWR/blend_position",Vector2(0,axis.length()))
