extends Node

const KEYS = [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_Y,JOY_BUTTON_X,JOY_BUTTON_B,JOY_BUTTON_A]
const NAMES = ["↑","←","→","↓","Y","X","B","A"]
const SKILLS = ["空白","疾跑","防擊退","突進","攻擊一","攻擊二","攻擊三"]
const OLD_DEFAULTS = [0,1,3,2,0,1,3,2,0,1,3,2,0,1,3,2]
const DEFAULTS = [0,1,3,2,0,1,3,2,0,1,3,2,0,4,6,5]
const ACTIONS = ["SprintActionButton","ArmsActionButton","DashActionButton"]
const AXES = ["move_left","move_right","move_forward","move_backward","look_up","look_down","look_left","look_right"]
var ui
var enabled = false
var slots = DEFAULTS.duplicate()
var axes = {}
var home = false
var triggers = {}
var held = -1
var status
var cells = []
var actions = []
var jumping = 0

func _ready():
	ui=get_parent()
	var saved_keys=ui.cfg.get_value("ui","attack_keys",[])
	if saved_keys is Array and saved_keys.size()==3 and saved_keys.all(func(k):return k is int and k>0):
		attack_keys=saved_keys.duplicate()
	enabled=ui.cfg.get_value("ui","gamepad",false)
	var saved=ui.cfg.get_value("ui","cross_slots",[])
	var legacy=not ui.cfg.get_value("ui","attack_slots",false)
	if saved is Array and saved.size()==16 and saved.all(func(v):return v is int and v>=0 and v<SKILLS.size()):
		slots=saved.map(func(v):return 0 if legacy and v==4 else v)
		if legacy and slots==OLD_DEFAULTS:slots=DEFAULTS.duplicate()
	for action in AXES:
		axes[action]=InputMap.action_get_events(action).filter(func(e):return e is InputEventJoypadMotion)
	Input.joy_connection_changed.connect(connection_changed)

func connection_changed(_device,_connected):
	clear_inputs()
	update_status.call_deferred()

func clear_inputs():
	triggers.clear()
	held=-1
	if jumping:
		Input.action_release("jump")
		jumping=0

func update_status():
	if not is_instance_valid(status):
		return
	var ids=Input.get_connected_joypads()
	status.text=("已連接　"+Input.get_joy_name(ids[0])) if ids.size() else "尚未連接手把，可使用鍵鼠"
	status.visible=enabled

func save():
	ui.cfg.set_value("ui","gamepad",enabled)
	ui.cfg.set_value("ui","attack_slots",true)
	ui.cfg.set_value("ui","cross_slots",slots.duplicate())
	if ui.cfg.save(ui.SAVE)!=OK:
		OS.alert("無法儲存手把設定。")

func set_navigation(value):
	for action in ["ui_accept","ui_cancel"]:
		var e=InputEventJoypadButton.new()
		e.button_index=JOY_BUTTON_A if action=="ui_accept" else JOY_BUTTON_B
		if value and not InputMap.action_has_event(action,e):
			InputMap.action_add_event(action,e)
		elif not value and InputMap.action_has_event(action,e):
			InputMap.action_erase_event(action,e)

func setup_home(box):
	home=true
	cancel_attacks()
	clear_inputs()
	set_navigation(true)
	var line=HBoxContainer.new()
	box.add_child(line)
	box.move_child(line,1)
	var mode=OptionButton.new()
	mode.name="InputMode"
	line.add_child(mode)
	mode.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mode.custom_minimum_size.y=42
	mode.add_theme_font_size_override("font_size",18)
	mode.add_item("操作方式　鍵盤滑鼠")
	mode.add_item("操作方式　手把")
	mode.select(int(enabled))
	var edit=Button.new()
	edit.name="GamepadSettings"
	edit.text="手把配置"
	line.add_child(edit)
	var keyboard=Button.new()
	keyboard.name="KeyboardSettings"
	keyboard.text="鍵盤設定"
	line.add_child(keyboard)
	var sync_buttons=func():
		edit.visible=enabled
		keyboard.visible=not enabled
	sync_buttons.call()
	keyboard.pressed.connect(func():keyboard_setup(box))
	status=Label.new()
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.clip_text=true
	status.modulate=Color("94dafa")
	box.add_child(status)
	box.move_child(status,2)
	update_status()
	mode.item_selected.connect(func(index):
		enabled=index==1
		sync_buttons.call()
		update_status()
		save())
	edit.pressed.connect(func():open_editor(box,edit))

func open_editor(box,edit):
	box.hide()
	ui.room.hide()
	var form=VBoxContainer.new()
	form.name="CrossSetup"
	box.get_parent().add_child(form)
	form.add_theme_constant_override("separation",12)
	var info=Label.new()
	info.text="十字技能設定\n按住 LT 或 RT 使用技能，← → 切換目標。\nA 選取前方目標　B 解除選取　Y 跳躍　X 重開本輪"
	info.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	form.add_child(info)
	var fields=[]
	for side in 2:
		var label=Label.new()
		label.text=["LT / L2","RT / R2"][side]
		label.modulate=Color("f4d698")
		form.add_child(label)
		var grid=GridContainer.new()
		grid.columns=4
		form.add_child(grid)
		for i in 8:
			var index=side*8+i
			var field=OptionButton.new()
			field.name="Slot%d"%index
			grid.add_child(field)
			field.custom_minimum_size=Vector2(155,42)
			for skill in SKILLS:
				field.add_item(NAMES[i]+"　"+skill)
			field.select(slots[index])
			fields.append(field)
	var buttons=HBoxContainer.new()
	form.add_child(buttons)
	for title in ["還原預設","取消","儲存"]:
		var b=Button.new()
		b.text=title
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		buttons.add_child(b)
		b.pressed.connect(func():
			if title=="還原預設":
				for j in 16:fields[j].select(DEFAULTS[j])
				return
			if title=="儲存":
				for j in 16:slots[j]=fields[j].selected
				save()
			form.queue_free()
			box.show()
			ui.room.show()
			edit.grab_focus())
	fields[0].grab_focus()

const ATTACK_KEYS=[KEY_5,KEY_6,KEY_7]
const SIGILS=[
	"M9 49 L39 9 L54 6 L49 21 Z M12 31 L32 51 L27 55 L8 36 Z",
	"M31 5 L16 35 L29 31 L21 59 L50 22 L36 25 L46 5 Z",
	"M32 4 L39 24 L59 32 L39 39 L32 60 L25 39 L5 32 L25 24 Z"
]
const NATIVE_KEYS=["ab1_sprint","ab2_arms","ab3_dash"]
var attack_keys=ATTACK_KEYS.duplicate()
var binding=-1
var draft=[]
var fields_keys=[]
var key_hint

func keyboard_setup(box):
	box.hide()
	ui.room.hide()
	var form=VBoxContainer.new()
	form.name="KeyboardSetup"
	box.get_parent().add_child(form)
	form.add_theme_constant_override("separation",10)
	draft=[]
	fields_keys=[]
	for key in NATIVE_KEYS:draft.append(SavedVariables.save_data.keybinds[key])
	draft.append_array(attack_keys)
	key_hint=Label.new()
	key_hint.text="點選技能後按新快捷鍵，可搭配 Ctrl、Alt、Shift。"
	form.add_child(key_hint)
	for i in 6:
		var field=Button.new()
		field.custom_minimum_size=Vector2(420,44)
		form.add_child(field)
		fields_keys.append(field)
		field.pressed.connect(func():
			binding=i
			key_hint.text="請按快捷鍵，Esc 取消指定"
			update_keys())
	var row=HBoxContainer.new()
	form.add_child(row)
	for title in ["還原預設","取消","儲存"]:
		var b=Button.new()
		b.text=title
		row.add_child(b)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			binding=-1
			if title=="還原預設":
				draft=[KEY_1,KEY_2,KEY_3,KEY_5,KEY_6,KEY_7]
				update_keys()
				return
			if title=="儲存":
				var reserved=[KEY_F8,KEY_ESCAPE]
				var native=SavedVariables.save_data.keybinds
				for k in native:
					if k not in NATIVE_KEYS:reserved.append(native[k])
				for code in draft:
					if code in reserved or draft.count(code)>1:
						key_hint.text=OS.get_keycode_string(code)+" 已使用，請換一個按鍵"
						update_keys()
						return
				for i in 3:
					GameEvents.emit_variable_saved("keybinds",NATIVE_KEYS[i],draft[i])
				attack_keys=draft.slice(3)
				ui.cfg.set_value("ui","attack_keys",attack_keys)
				save()
			form.queue_free()
			box.show()
			ui.room.show())
	update_keys()

func update_keys():
	for i in 6:
		fields_keys[i].text=SKILLS[i+1]+"　"+("…" if binding==i else OS.get_keycode_string(draft[i]))

func add_display(parent,with_key):
	for part in ["CooldownSweep","CooldownMargin","KeybindMargin"]:
		if part=="KeybindMargin" and not with_key:continue
		var copy=actions[0].get_node(part).duplicate(0)
		parent.add_child(copy)
		copy.mouse_filter=Control.MOUSE_FILTER_IGNORE
		for child in copy.get_children():child.mouse_filter=Control.MOUSE_FILTER_IGNORE

func cooldown_display(parent,texture,timer):
	var sweep=parent.get_node("CooldownSweep")
	var label=parent.get_node("CooldownMargin/CooldownLabel")
	var remaining=timer.time_left if is_instance_valid(timer) else 0.0
	sweep.texture_progress=texture
	sweep.value=int(100*remaining/timer.wait_time) if remaining>0 else 0
	label.visible=remaining>0
	if remaining>0:label.text="%3.f"%(int(remaining)+1)

var gcd
var attack_icons=[]
var next_skill=0
const QUEUE_WINDOW=0.5
var queued_skill=0

func add_combo_frame(parent):
	var frame=Panel.new()
	frame.name="ComboFrame"
	parent.add_child(frame)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style=StyleBoxFlat.new()
	style.draw_center=false
	style.border_color=Color("ffea83")
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.shadow_color=Color("ff8800dc")
	style.shadow_size=5
	frame.add_theme_stylebox_override("panel",style)
	frame.hide()


func attack_icon(i):
	var image=Image.new()
	var svg='<svg width="64" height="64" xmlns="http://www.w3.org/2000/svg"><defs><radialGradient id="g"><stop stop-color="#%s"/><stop offset="1" stop-color="#101325"/></radialGradient></defs><rect x="1" y="1" width="62" height="62" rx="8" fill="url(#g)" stroke="#d7c4a3" stroke-width="2"/><path fill="#fff7d9" d="%s"/></svg>'
	image.load_svg_from_string(svg % [["00a6ee","e65317","ae46e8"][i],SIGILS[i]])
	return ImageTexture.create_from_image(image)

func setup_attacks(layer,bar):
	queued_skill=0
	next_skill=0
	gcd=Timer.new()
	layer.add_child(gcd)
	gcd.one_shot=true
	gcd.timeout.connect(finish_gcd)
	var row=bar.find_child("ButtonsContainer",true,false) if bar else null
	if not row:
		row=HBoxContainer.new()
		layer.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		row.position+=Vector2(-72,-75)
	for i in 3:
		if attack_icons.size()<=i:attack_icons.append(attack_icon(i))
		var button=TextureButton.new()
		button.name="PracticeAttack%d"%(i+1)
		button.ignore_texture_size=true
		button.stretch_mode=TextureButton.STRETCH_SCALE
		button.custom_minimum_size=Vector2(45,45)
		button.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
		button.texture_normal=attack_icons[i]
		button.focus_mode=Control.FOCUS_NONE
		button.tooltip_text=SKILLS[i+4]+"（共用冷卻 2.5 秒）"
		row.add_child(button)
		button.pressed.connect(attack.bind(i+4))
		actions.append(button)
		add_display(button,true)
		button.get_node("KeybindMargin/KeybindLabel").text=OS.get_keycode_string(attack_keys[i])
		button.tooltip_text+=" "+OS.get_keycode_string(attack_keys[i])
		add_combo_frame(button)
	refresh_attacks()

func cancel_attacks():
	queued_skill=0
	next_skill=0
	if is_instance_valid(gcd):gcd.stop()

func finish_gcd():
	if queued_skill:
		attack(queued_skill)
	else:
		refresh_attacks()

func attack(skill):
	if home or not is_instance_valid(gcd) or not gcd.is_inside_tree():return
	if not gcd.is_stopped():
		if gcd.time_left<=QUEUE_WINDOW:queued_skill=skill
		return
	queued_skill=0
	if skill==4:next_skill=5
	elif skill==5 and next_skill==5:next_skill=6
	else:next_skill=0
	gcd.start(2.5)
	refresh_attacks()

func refresh_attacks():
	var cooling=not gcd.is_stopped()
	for i in 3:
		var button=actions[i+3]
		button.get_node("ComboFrame").visible=next_skill==i+4
		button.disabled=cooling and gcd.time_left>QUEUE_WINDOW
		cooldown_display(button,button.texture_normal,gcd)

func attach(scene,layer):
	home=false
	clear_inputs()
	set_navigation(false)
	cells.clear()
	actions.clear()
	for action in AXES:
		for e in axes[action]:
			if enabled and not InputMap.action_has_event(action,e):
				InputMap.action_add_event(action,e)
			elif not enabled and InputMap.action_has_event(action,e):
				InputMap.action_erase_event(action,e)
	var bar=scene.find_child("ActionBar",true,false)
	if bar:
		var dash=bar.find_child("DashActionButton",true,false)
		if dash and dash.action_pressed.is_connected(bar.on_dash_pressed):
			dash.action_pressed.disconnect(bar.on_dash_pressed)
			dash.action_pressed.connect(dash_forward.bind(bar))
	for key in ACTIONS:
		actions.append(scene.find_child(key,true,false))
	setup_attacks(layer,bar)
	if not enabled:return
	if bar:bar.hide()
	for side in 2:
		for i in 8:
			var direction=[Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN][i%4]
			var center=Vector2([-207,-77,77,207][side*2+int(i/4)],-80)
			var tile=Panel.new()
			layer.add_child(tile)
			tile.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
			tile.size=Vector2(40,40)
			tile.position+=center+direction*42-tile.size/2
			tile.mouse_filter=Control.MOUSE_FILTER_IGNORE
			var style=StyleBoxFlat.new()
			style.bg_color=Color("16171828")
			style.border_color=Color("efe3c44a")
			style.set_border_width_all(1)
			style.set_corner_radius_all(5)
			tile.add_theme_stylebox_override("panel",style)
			var icon=TextureRect.new()
			tile.add_child(icon)
			icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.position=Vector2(1,1)
			icon.size=Vector2(38,38)
			icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
			add_display(icon,false)
			add_combo_frame(tile)
			cells.append(tile)
	refresh_bar()

func dash_forward(bar):
	var pc=bar.player
	if not is_instance_valid(pc):return
	var c=pc.find_child("PlayerMovementController",true,false)
	if not c:return
	var forward=Vector3.FORWARD.rotated(Vector3.UP,pc.get_model_rotation().y)
	var destination=pc.global_position+forward*c.dash_distance
	var tween=pc.create_tween()
	tween.tween_property(pc,"global_position",destination,c.dash_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _process(_delta):
	if is_instance_valid(gcd) and not gcd.is_stopped():refresh_attacks()
	if enabled and cells.size() and is_instance_valid(cells[0]):
		refresh_bar()

func refresh_bar():
	for i in cells.size():
		var skill=slots[i]
		var icon=cells[i].get_child(0)
		var action=actions[skill-1] if skill else null
		var available=is_instance_valid(action) and action.visible
		icon.texture=action.texture_normal if available else null
		var color=Color("f9da90") if held==int(i/8) else Color.WHITE
		var timer=null
		if available:timer=gcd if skill>=4 else action.find_child("CooldownTimer",true,false)
		cooldown_display(icon,icon.texture,timer)
		cells[i].self_modulate=Color(1,1,1,0.55) if held>=0 and held!=int(i/8) else Color.WHITE
		cells[i].get_node("ComboFrame").visible=skill>=4 and skill==next_skill
		icon.modulate=color

func target(step):
	var scene=get_tree().current_scene
	var ctrl=scene.get_node_or_null("Controllers/TargetController")
	if not ctrl:return
	if step==0 and is_instance_valid(ctrl.current_target):return
	var pool=ctrl.valid_targets.filter(func(t):return is_instance_valid(t) and t.is_visible_in_tree())
	if pool.is_empty():return
	var pc=scene.get_node("Characters/Player")
	var cam=get_viewport().get_camera_3d()
	if cam:
		pool.sort_custom(func(a,b):return cam.unproject_position(a.global_position).x<cam.unproject_position(b.global_position).x)
	var chosen=null
	if step==0:
		var facing=Vector3.FORWARD.rotated(Vector3.UP,pc.get_model_rotation().y)
		var best=0.0
		for t in pool:
			var delta=t.global_position-pc.global_position
			delta.y=0
			var score=facing.dot(delta.normalized())
			if score>best:
				best=score
				chosen=t
	else:
		var current=pool.find(ctrl.current_target)
		if current<0:current=-1 if step>0 else 0
		chosen=pool[posmod(current+step,pool.size())]
	if chosen:
		ctrl.tab_index=ctrl.valid_targets.find(chosen)
		ctrl.change_target(chosen)

func _input(e):
	if home:
		if binding>=0 and e is InputEventKey:
			get_viewport().set_input_as_handled()
			if not e.pressed or e.echo or e.keycode in [KEY_NONE,KEY_SHIFT,KEY_ALT,KEY_CTRL,KEY_META]:return
			if e.keycode!=KEY_ESCAPE:draft[binding]=e.get_keycode_with_modifiers()
			binding=-1
			key_hint.text="按儲存套用設定"
			update_keys()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.get_keycode_with_modifiers() in attack_keys:
		if ui.room.panel.visible or not is_instance_valid(gcd):return
		if get_viewport().gui_get_focus_owner() is LineEdit:return
		var bar=get_tree().current_scene.find_child("ActionBar",true,false)
		if bar and e.get_keycode_with_modifiers() in bar.keybinds.values():return
		var menu=get_tree().current_scene.find_child("KeybindsMenuContainer",true,false)
		if menu and menu.is_visible_in_tree():return
		attack(4+attack_keys.find(e.get_keycode_with_modifiers()))
		return
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		var side=int(e.axis==JOY_AXIS_TRIGGER_RIGHT)
		if e.axis_value>=0.5 and not triggers.has(side):
			triggers[side]=true
			held=side
		elif e.axis_value<0.35:
			triggers.erase(side)
			if held==side:held=1-side if triggers.has(1-side) else -1
		return
	if not e is InputEventJoypadButton:return
	if e.button_index not in KEYS and e.button_index!=JOY_BUTTON_START:return
	get_viewport().set_input_as_handled()
	if not e.pressed:
		if jumping==e.button_index+1:clear_jump()
		return
	if not enabled or not cells.size() or not is_instance_valid(cells[0]):return
	if e.button_index==JOY_BUTTON_START:
		ui.room.flip()
		return
	if ui.room.panel.visible:return
	if held<0:
		match e.button_index:
			JOY_BUTTON_A:target(0)
			JOY_BUTTON_B:
				var ctrl=get_tree().current_scene.get_node_or_null("Controllers/TargetController")
				if ctrl and is_instance_valid(ctrl.current_target):ctrl.change_target(null)
			JOY_BUTTON_Y:
				jumping=e.button_index+1
				Input.action_press("jump")
			JOY_BUTTON_X:
				if ui.room.active():
					if ui.room.host and ui.room.started:ui.room.reload_host()
				else:
					var reset=get_tree().current_scene.find_child("ResetButton",true,false)
					if reset and not reset.disabled:reset.pressed.emit()
			JOY_BUTTON_DPAD_LEFT:target(-1)
			JOY_BUTTON_DPAD_RIGHT:target(1)
		return
	var skill=slots[held*8+KEYS.find(e.button_index)]
	if skill>=4:
		attack(skill)
	elif skill>0:
		var action=actions[skill-1]
		if is_instance_valid(action) and action.visible and not action.disabled:
			action._on_pressed()

func clear_jump():
	Input.action_release("jump")
	jumping=0
