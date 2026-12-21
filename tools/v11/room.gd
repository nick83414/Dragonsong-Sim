extends CanvasLayer

const JOBS = ["MT","ST","H1","H2","D1","D2","D3","D4"]
const KEYS = ["t1","t2","h1","h2","m1","m2","r1","r2"]
const PHASES = ["P3 墮天龍炎衝","P5 風槍","P5 死刻","P6 雙龍","P7 百京核爆劍","P2 聖杖・隕石","P4 龍眼"]
const VERSION = "DSRTW728"
const DISCOVERY = 24681
var tw
var panel = PanelContainer.new()
var box = VBoxContainer.new()
var toggle = Button.new()
var nick = LineEdit.new()
var address = LineEdit.new()
var port = LineEdit.new()
var job = OptionButton.new()
var create = Button.new()
var join = Button.new()
var leave = Button.new()
var retry = Button.new()
var status = Label.new()
var roster = Label.new()
var lan = VBoxContainer.new()
var found = {}
var radio: PacketPeerUDP
var peer: ENetMultiplayerPeer
var host = false
var members = {}
var remotes = {}
var players = {}
var round_id = 0
var phase = 0
var waiting = {}
var started = false
var loading = false
var deadline = 0
var elapsed = 0.0
var beacon_time = 0.0
var notice = ""
var original = {}
var local_job = 0
var practice
var refreshing = false
var tick = 0
var received = {}
var local_ips = []
var pending_drop = []
var ready_local = false
var received_ids = []
var names = {}

var solo_meteor = false
var meteor_mask = 0
var solo_mode = 0
var meteor_mode = 0
var solo_pair = [0,1]
var meteor_pair = [0,1]

func target_mode():
	return meteor_mode if active() else solo_mode

func target_pair():
	return meteor_pair if active() else solo_pair

func valid_pair(a,b):
	return a!=b and (a<4)==(b<4)

func target_mask(slot):
	if target_mode()==4:
		var pair = target_pair()
		return (1<<pair[0]) | (1<<pair[1])
	return meteor_mask if active() else ((1<<slot) if solo_meteor else 0)


func valid_meteors(mask):
	if (mask & 15) and (mask & 240):
		return false
	return String.num_int64(mask,2).count("1")<=2

func request_meteor(slot,enabled):
	if meteor_mode!=0:
		return
	if not host:
		send(1,["meteor",round_id,enabled])
		return
	var mask = meteor_mask | (1<<slot) if enabled else meteor_mask & ~(1<<slot)
	if valid_meteors(mask) and mask!=meteor_mask:
		meteor_mask = mask
		reload_host()

func active():
	return peer != null and not members.is_empty()

func row(title,field):
	var h = HBoxContainer.new()
	var label = Label.new()
	label.text = title
	label.custom_minimum_size.x = 78
	h.add_child(label)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(field)
	box.add_child(h)

func btn(h,b,title,action):
	b.text = title
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	h.add_child(b)

func _ready():
	tw = get_parent()
	layer = 98
	process_mode = PROCESS_MODE_ALWAYS
	btn(self,toggle,"連線（F8）",flip)
	toggle.position = Vector2(716,7)
	toggle.size = Vector2(168,37)
	add_child(panel)
	panel.position = Vector2(577,50)
	panel.custom_minimum_size.x = 446
	var style = StyleBoxFlat.new()
	style.bg_color = Color("101a27f4")
	style.set_corner_radius_all(8)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel",style)
	panel.add_child(box)
	box.add_theme_constant_override("separation",7)
	var title = Label.new()
	title.text = "絕龍詩   /   好友連線     ·     V" + preload("res://tw/updater.gd").VERSION
	title.modulate = Color("94dafa")
	box.add_child(title)
	nick.text = "Player"
	nick.max_length = 16
	row("名稱",nick)
	for r in JOBS:
		job.add_item(r)
	row("職位",job)
	address.text = "127.0.0.1"
	address.max_length = 45
	row("房主 IP",address)
	port.text = "24680"
	port.max_length = 5
	row("Port",port)
	var h = HBoxContainer.new()
	box.add_child(h)
	btn(h,create,"建立房間",connect_room.bind(true))
	btn(h,join,"加入",connect_room.bind(false))
	btn(h,leave,"離開",disconnect_room.bind("已離開房間"))
	btn(h,retry,"重開",reload_host)
	for label in [status,roster]:
		label.custom_minimum_size.x = 405
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	box.add_child(lan)
	for ip in IP.get_local_addresses():
		if "." in ip and not ":" in ip and not ip.begins_with("127."):
			local_ips.append(ip)
	panel.hide()
	visible = false
	refresh()

func flip():
	panel.visible = not panel.visible
	if not panel.visible:
		get_viewport().gui_release_focus()
	elif peer==null:
		job.select(clampi(SavedVariables.save_data.settings.player_role,0,7))
	refresh()

func _input(e):
	if visible and panel.visible and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if not panel.get_global_rect().has_point(e.position) and not toggle.get_global_rect().has_point(e.position) and not job.get_popup().visible and not toggle.get_global_rect().has_point(e.position):
			flip()
	if not visible or not e is InputEventKey:
		return
	if e.pressed and not e.echo and (e.keycode==KEY_F8 or (panel.visible and e.keycode==KEY_ESCAPE)):
		flip()
		get_viewport().set_input_as_handled()
	elif panel.visible and get_viewport().gui_get_focus_owner() is LineEdit:
		return
	elif active() and (e.is_action("pause") or (not host and e.is_action("reset"))):
		get_viewport().set_input_as_handled()

func refresh():
	for field in [nick,address,port]:
		field.editable = peer==null
	job.disabled = peer!=null
	create.disabled = peer!=null
	join.disabled = peer!=null
	leave.disabled = peer==null
	retry.visible = active() and host
	retry.disabled = not started
	lan.visible = peer==null
	status.text = notice
	status.modulate = Color("afdfed")
	roster.text = ""
	toggle.text = "連線（F8）"
	if active():
		toggle.text = "房間 %d/8（F8）"%members.size()
		status.text = ("房主" if host else "隊員")+"　"+PHASES[phase]+"　"+("練習中" if started else "同步中")
		if host:
			status.text += "\n本機 IP　"+", ".join(local_ips)
		var list = []
		for entry in members.values():
			list.append(JOBS[entry[0]]+" "+entry[1])
		roster.text = "　 /　".join(list)
		if notice!="":
			roster.text += "\n"+notice
	elif peer==null:
		roster.text = "區網房間（點一下加入）\n找不到時請輸入房主的區網或虛擬區網 IP。\n請只與信任的朋友連線，加入時全隊會重開。"
	redraw_rooms()
	panel.reset_size()

func redraw_rooms():
	for c in lan.get_children():
		c.queue_free()
	if peer!=null:
		return
	for ip in found.keys().slice(0,4):
		var data = found[ip]
		var b = Button.new()
		btn(lan,b,"%s　%s　%d/8　%s"%[data[0],PHASES[data[1]],data[2],ip],quick_join.bind(ip,data[3]))

func quick_join(ip,p):
	address.text = ip
	port.text = str(p)
	connect_room(false)

func discovery(delta):
	var advertise = active() and host
	var search = panel.visible and peer==null
	if not advertise and not search:
		if radio:
			radio.close()
			radio = null
		return
	if not radio:
		radio = PacketPeerUDP.new()
		if advertise:
			radio.set_broadcast_enabled(true)
			radio.set_dest_address("255.255.255.255",DISCOVERY)
		elif radio.bind(DISCOVERY,"0.0.0.0")!=OK:
			radio = null
			panel.set_tooltip_text("無法搜尋，可直接輸入 IP")
			return
	beacon_time -= delta
	if advertise:
		if beacon_time<=0:
			beacon_time = 1.5
			radio.put_packet(JSON.stringify([VERSION,nick.text,phase,members.size(),port.text.to_int()]).to_utf8_buffer())
		return
	for i in mini(10,radio.get_available_packet_count()):
		var bytes = radio.get_packet()
		var ip = radio.get_packet_ip()
		if bytes.size()>180:
			continue
		var a = JSON.parse_string(bytes.get_string_from_utf8())
		if a is Array and a.size()==5 and a[0]==VERSION and a[1] is String and num(a[2],6) and num(a[3],8) and num(a[4],65535):
			found[ip] = [clean(a[1]),int(a[2]),int(a[3]),int(a[4]),Time.get_ticks_msec()]
	if beacon_time<=0:
		beacon_time = 2
		for ip in found.keys():
			if Time.get_ticks_msec()-found[ip][4]>5500:
				found.erase(ip)
		redraw_rooms()

func num(v,limit):
	return (v is float or v is int) and v>=0 and v<=limit and v==floor(v)

func clean(v):
	return v.replace("\n"," ").replace("\r"," ").strip_edges().left(16)

func connect_room(server):
	if peer:
		return
	var p = port.text.to_int()
	if p<1024 or p>65535 or p==DISCOVERY or not port.text.is_valid_int() or (not server and not address.text.is_valid_ip_address()):
		notice = "請檢查 IP 及 Port（1024～65535，保留 24681）"
		refresh()
		return
	if radio:
		radio.close()
		radio = null
	host = server
	local_job = job.selected
	if clean(nick.text)=="":
		nick.text = "Player"
	peer = ENetMultiplayerPeer.new()
	peer.peer_connected.connect(connected)
	peer.peer_disconnected.connect(lost)
	var result = peer.create_server(p,7) if host else peer.create_client(address.text,p)
	if result!=OK:
		peer = null
		notice = "無法開啟連線，請確認連接埠未被占用。"
		refresh()
		return
	original = {"role":SavedVariables.save_data.settings.player_role,"strat":tw.strategy,"marker":tw.markers,"angle":tw.angle_index,"seq":DsrGlobal.p6_selected_seq}
	for section in ["p3","p5","p6"]:
		original[section]=DsrSavedVariables.save_data[section].duplicate(true)
	notice = "連線中…"
	deadline = Time.get_ticks_msec()+10000
	if host:
		meteor_mode = solo_mode
		meteor_pair = solo_pair.duplicate()
		meteor_mask = (1<<local_job) if solo_meteor else 0
		members[1]=[local_job,clean(nick.text)]
		notice = ""
		if tw.has_node("PhasePicker"):
			loading = true
			phase = tw.PHASE_ORDER[0]
			tw.switch_phase(phase)
		else:
			reload_host()
	refresh()

func connected(id):
	if not host and id==1:
		send(1,["hello",VERSION,local_job,clean(nick.text)])

func remove_member(id):
	if members.has(id):
		meteor_mask &= ~(1<<members[id][0])
		members.erase(id)

func lost(id):
	pending_drop.append(id)

func send(id,msg,fast=false):
	if not peer or peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.set_target_peer(id)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	peer.put_packet(JSON.stringify(msg).to_utf8_buffer())

func broadcast(msg,fast=false):
	for id in members:
		if id!=1:
			send(id,msg,fast)

func disconnect_room(reason):
	var reload = active()
	if peer:
		peer.close()
	peer = null
	host = false
	members.clear()
	meteor_mask = 0
	waiting.clear()
	remotes.clear()
	players.clear()
	received.clear()
	pending_drop.clear()
	received_ids.clear()
	started = false
	ready_local = false
	loading = false
	deadline = 0
	notice = reason
	if reload:
		SavedVariables.save_data.settings.player_role = original.role
		tw.strategy = original.strat
		tw.markers = original.marker
		tw.angle_index = original.angle
		DsrGlobal.p6_selected_seq = original.seq
		for section in ["p3","p5","p6"]:
			DsrSavedVariables.save_data[section]=original[section]
		if get_tree().current_scene:
			get_tree().current_scene.process_mode = Node.PROCESS_MODE_INHERIT
			get_tree().reload_current_scene.call_deferred()
	panel.show()
	refresh()

func reload_host():
	if not active() or not host or loading:
		return
	loading = true
	started = false
	ready_local = false
	get_tree().reload_current_scene.call_deferred()

func before_scene(scene):
	if not active():
		return
	started = false
	ready_local = false
	remotes.clear()
	names.clear()
	players.clear()
	received.clear()
	waiting.clear()
	if host:
		round_id = int(Time.get_ticks_usec()%2000000000)+1
	SavedVariables.save_data.settings.player_role = local_job
	if scene.scene_file_path.contains("/p6/") and DsrSavedVariables.save_data.p6.first_vow==0:
		DsrSavedVariables.save_data.p6.first_vow = 1+round_id%4
		refreshing = true
	seed(round_id)

func after_scene(scene,seq):
	show()
	phase = seq.get_selected_id()
	practice = scene.get_node_or_null("Practice3D")
	if refreshing:
		DsrSavedVariables.save_data.p6.first_vow=0
		refreshing=false
	if not active():
		return
	loading = false
	var controller = scene.find_child("PartyController",true,false)
	var party=controller.party
	if phase==4:
		players[local_job]=scene.get_node("Characters/Player")
		for info in members.values():
			var i=info[0]
			if i==local_job:
				continue
			var avatar=controller.bot_scene.instantiate()
			avatar.set_parameters(KEYS[i],controller.models[KEYS[i]],players[local_job].position)
			scene.get_node("Characters").add_child(avatar)
			avatar.collision_layer=0
			avatar.collision_mask=0
			players[i]=avatar
	else:
		for i in 8:
			players[i] = party[KEYS[i]]
	if not host:
		apply_assignments(scene,received_ids)
	var role_select = scene.find_child("RoleSelectButton",true,false)
	role_select.disabled = true
	for c in role_select.get_children():
		if c is BaseButton:
			c.disabled = true
	if not host:
		seq.disabled = true
		tw.strategy_button.disabled = true
		scene.find_child("ResetButton",true,false).disabled = true
		seq.get_node("EncounterConfigButton").hide()
		var w = scene.get_node_or_null("Practice3D")
		if w and w.angle_menu:
			w.angle_menu.disabled = true
	for id in members:
		var slot = members[id][0]
		if slot==local_job:
			continue
		var body = players[slot]
		body.set_physics_process(false)
		var tag = Label3D.new()
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.fixed_size = true
		tag.pixel_size = 0.0008
		tag.modulate = Color("8ce8fa")
		tag.position.y = 3.3
		tag.text = members[id][1]
		body.add_child(tag)
		names[slot] = tag
	scene.process_mode = Node.PROCESS_MODE_DISABLED
	ready_local = true
	deadline = Time.get_ticks_msec()+20000
	if host:
		var sv = DsrSavedVariables.save_data
		var lineup = []
		for r in sv.p5.lineup:
			lineup.append(KEYS.find(r))
		var setup = [phase,round_id,tw.strategy,tw.markers,tw.angle_index,DsrGlobal.p6_selected_seq,sv.p3.nidhogg,sv.p5.dooms,sv.p6.first_vow,sv.p6.wroth,sv.p6.wb_1,sv.p6.wb_2,sv.p6.t_markers,meteor_mask,meteor_mode,meteor_pair[0],meteor_pair[1]]
		for id in members:
			if id!=1:
				waiting[id]=true
				send(id,["load",setup,lineup,members.values(),assignments(scene)])
		try_start()
	else:
		send(1,["ready",round_id])
	refresh()

func try_start():
	if host and ready_local and waiting.is_empty() and not started and not loading:
		broadcast(["go",round_id])
		begin()

var showing_failure = false
var seen_failures = {}

func duplicate_failure(text):
	var now = Time.get_ticks_msec()
	if now-seen_failures.get(text,-2000)<1200:
		return true
	seen_failures[text] = now
	return false

func share_failure(label):
	var text = label.text
	if text.is_empty():
		return
	var role = local_job
	if text.begins_with("【"):
		var tag = text.get_slice("】",0).trim_prefix("【")
		if JOBS[local_job] not in tag.split("、"):
			label.hide()
			return
		text = text.get_slice("】",1)
	elif text.contains("你") or text.contains("玩家"):
		text = text.replace("你","").replace("玩家","")
	else:
		role = 8
		for i in 8:
			if text.begins_with(JOBS[i]):
				role = i
				text = text.trim_prefix(JOBS[i]).replace("（電腦）","").strip_edges()
				break
		# A human reports their own hits. Only the host reports team and bot hits.
		if role<8 and role!=local_job and members.values().any(func(m):return m[0]==role):
			label.hide()
			return
		if not host and role!=local_job:
			label.hide()
			return
	text = text.strip_edges().left(150)
	label.text = failure_label(role,text)
	if duplicate_failure(label.text):
		label.hide()
		return
	var msg = ["fail",round_id,role,text]
	if host:
		broadcast(msg)
	else:
		send(1,msg)

func failure_label(role,text):
	return "【%s】%s"%[JOBS[role] if role<8 else "隊伍",text]

func receive_failure(id,a):
	if not started or a.size()!=4 or a[1]!=round_id or not num(a[2],8) or not a[3] is String:
		return
	var role = int(a[2])
	if host:
		if not members.has(id) or members[id][0]!=role:
			return
	elif id!=1 or role==local_job:
		return
	var body = a[3]
	if body.is_empty() or body.length()>150 or body.contains("【") or body.contains("】") or body.contains("\n") or body.contains("\r"):
		return
	var text = failure_label(role,body)
	if duplicate_failure(text):
		return
	if host:
		broadcast(a)
	var scene = get_tree().current_scene
	var list = scene.get_node_or_null("UI/FailList") if scene else null
	if list:
		showing_failure = true
		list.add_fail(text)
		showing_failure = false

func begin():
	if not ready_local or not get_tree().current_scene:
		return
	get_tree().current_scene.process_mode = Node.PROCESS_MODE_INHERIT
	seen_failures.clear()
	seed(round_id+71)
	started = true
	deadline = 0
	tick = 0
	notice = ""
	refresh()

func receive_load(a):
	if a.size()!=5 or not a[4] is Array or not a[1] is Array or not a[2] is Array or not a[3] is Array:
		return
	for v in a[4]:
		if not num(v,7):
			return
	received_ids=a[4]
	var setup = a[1]
	var limits = [6,2000000001,4,5,3,4,1,2,8,2,2,2,2,255,4,7,7]
	if setup.size()!=limits.size() or a[2].size()!=8 or a[3].size()>8:
		return
	for i in limits.size():
		if not num(setup[i],limits[i]):
			return
	if int(setup[14])==1 or not valid_pair(int(setup[15]),int(setup[16])):
		return
	if not valid_meteors(int(setup[13])):
		return
	var lineup = []
	for slot in a[2]:
		if not num(slot,7) or KEYS[int(slot)] in lineup:
			return
		lineup.append(KEYS[int(slot)])
	var list = {}
	for item in a[3]:
		if not item is Array or item.size()!=2 or not num(item[0],7) or not item[1] is String:
			return
		list[int(item[0])]=[int(item[0]),clean(item[1])]
	if not list.has(local_job):
		return
	members = list
	round_id = int(setup[1])
	tw.strategy=int(setup[2])
	tw.markers=int(setup[3])
	tw.angle_index=int(setup[4])
	meteor_mask=int(setup[13])
	meteor_mode=int(setup[14])
	meteor_pair=[int(setup[15]),int(setup[16])]
	DsrGlobal.p6_selected_seq=int(setup[5])
	var sv=DsrSavedVariables.save_data
	sv.p3.nidhogg=int(setup[6])
	sv.p5.dooms=int(setup[7])
	sv.p5.lineup=lineup
	for i in 5:
		sv.p6[["first_vow","wroth","wb_1","wb_2","t_markers"][i]]=int(setup[8+i])
	started=false
	ready_local=false
	loading=true
	deadline=Time.get_ticks_msec()+20000
	phase=int(setup[0])
	tw.training=phase-5 if phase>=5 else -1
	Global.selected_sequence_index=0 if phase>=5 else phase
	sv.settings.selected_seq=Global.selected_sequence_index
	get_tree().change_scene_to_file.call_deferred("res://scenes/dsr/"+tw.BASE_SCENES[Global.selected_sequence_index]+".tscn")
	refresh()

func packet(id,a):
	if not a is Array or a.is_empty() or not a[0] is String:
		return
	match a[0]:
		"hello":
			if not host or members.has(id) or a.size()!=4 or a[1]!=VERSION or not num(a[2],7) or not a[3] is String:
				return
			for info in members.values():
				if info[0]==int(a[2]):
					send(id,["busy"])
					return
			members[id]=[int(a[2]),clean(a[3])]
			reload_host()
		"busy":
			if not host and id==1:
				disconnect_room("職位已被選用，請改選其他職位。")
		"load":
			if not host and id==1:
				receive_load(a)
		"ready":
			if host and waiting.has(id) and a.size()==2 and a[1]==round_id:
				waiting.erase(id)
				try_start()
		"go":
			if not host and id==1 and a.size()==2 and a[1]==round_id:
				begin()
		"meteor":
			if host and phase==5 and started and members.has(id) and a.size()==3 and a[1]==round_id and a[2] is bool:
				request_meteor(members[id][0],a[2])
		"fail":
			receive_failure(id,a)
		"p2_warning":
			if not host and id==1 and phase==5 and started and is_instance_valid(practice) and a.size()==4 and a[1]==round_id:
				if num(a[2],3) and a[2]>0 and num(a[3],255) and a[3]>0:
					practice.party_warning(int(a[2]),int(a[3]))
		"eyes":
			if host or id!=1 or phase!=6 or not started or not is_instance_valid(practice) or a.size()!=6 or a[1]!=round_id:
				return
			if not num(a[2],100) or int(a[2])!=practice.idx or not a[3] is Array or not a[4] is Array or a[3].size()!=4 or a[4].size()!=8 or not num(a[5],2000000000):
				return
			var colors=[]
			for slot in a[3]:
				if not num(slot,7) or int(slot) in colors:
					return
				colors.append(int(slot))
			for t in a[4]:
				if not (t is float or t is int) or not (t>=0 and t<=3):
					return
			if received.get(-1,-1)<a[5]:
				received[-1]=a[5]
				practice.red_team=colors
				practice.cooldown=a[4]
		"pos":
			if not started or a.size()!=9 or a[1]!=round_id or not num(a[2],7) or not num(a[3],2000000000):
				return
			var slot=int(a[2])
			if slot==local_job or (host and (not members.has(id) or members[id][0]!=slot)) or (not host and (id!=1 or not members.has(slot))):
				return
			for i in range(4,8):
				if not (a[i] is float or a[i] is int) or not is_finite(a[i]) or abs(a[i])>150:
					return
			if not a[8] is bool or received.get(slot,-1)>=a[3]:
				return
			received[slot]=a[3]
			remotes[slot]=[Vector3(a[4],a[5],a[6]),a[7],a[8]]
			if host:
				broadcast(a,true)

func motion(delta):
	if not started or not is_instance_valid(players.get(local_job)):
		return
	for slot in remotes:
		var body = players[slot]
		var state = remotes[slot]
		var prior=body.position
		body.position = prior.lerp(state[0],minf(1.0,delta*28))
		var speed = body.position.distance_to(prior)/maxf(delta,0.001)
		if body.get("anim_tree"):
			body.anim_tree.set("parameters/conditions/idle",speed<0.35)
			body.anim_tree.set("parameters/conditions/running",speed>=0.35)
		body.rotation.y = state[1]
		body.kb_resist = state[2]
	elapsed += delta
	if elapsed<0.05:
		return
	elapsed=0
	tick+=1
	var pc=players[local_job]
	var p=pc.position
	var msg=["pos",round_id,local_job,tick,p.x,p.y,p.z,pc.get_model_rotation().y,pc.kb_resist]
	if host:
		broadcast(msg,true)
		if phase==6 and tick%2==0 and is_instance_valid(practice) and practice.red_team.size()==4:
			broadcast(["eyes",round_id,practice.idx,practice.red_team,practice.cooldown,tick],true)
	else:
		send(1,msg,true)

func _process(delta):
	if not visible:
		return
	discovery(delta)
	if not peer:
		return
	peer.poll()
	if not host and (peer.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED or 1 in pending_drop):
		disconnect_room("與房主的連線已中斷。")
		return
	for id in pending_drop:
		if members.has(id):
			remove_member(id)
			reload_host()
	pending_drop.clear()
	for i in mini(128,peer.get_available_packet_count()):
		var id=peer.get_packet_peer()
		var bytes=peer.get_packet()
		if bytes.size()<2048:
			packet(id,JSON.parse_string(bytes.get_string_from_utf8()))
		if not peer:
			return
	if deadline>0 and Time.get_ticks_msec()>deadline:
		if host:
			for id in waiting:
				peer.disconnect_peer(id,true)
				remove_member(id)
			deadline=0
			reload_host()
		else:
			disconnect_room("連線逾時，請確認 IP、Port 與房主版本。")
		return
	motion(delta)

func install_hooks(scene):
	if tw.training>=0:
		return
	for key in ["LimitCut","Wrath","Death","Wyrm1","Wyrm2","Wings1","Wings2","Wroth","ExaflareSeq"]:
		if not active() and key!="Death":
			continue
		var node = scene.find_child(key,true,false)
		if not node or not node.get_script():
			continue
		var custom = (key in ["Wyrm1","Wyrm2"] and tw.strategy>=3) or (key=="Wroth" and tw.strategy==4)
		var adapter=load("res://tw/death_anchor.gd") if not active() else load("res://tw/net_"+key+("_tw" if custom else "")+".gd")
		if not adapter or not adapter.can_instantiate():
			continue
		var exports={}
		for prop in node.get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.usage & PROPERTY_USAGE_STORAGE:
				exports[prop.name]=node.get(prop.name)
		node.set_script(adapter)
		for prop in exports:
			node.set(prop,exports[prop])

# Encode assignments by role, never by instance ID. No remote property paths.
func assignment_groups(scene):
	var n=scene.get_node("EncounterController").get_child(0)
	match phase:
		0: return [n.party.lc1,n.party.lc2,n.party.lc3]
		1: return [n.party.pre,n.party.post]
		2: return [n.party_doom,n.no_dooms]
	return []

func assignments(scene):
	var ids=[]
	for group in assignment_groups(scene):
		for pc in (group.values() if group is Dictionary else group):
			ids.append(KEYS.find(pc.get_role()))
	if phase==0:
		ids.append(scene.find_child("LimitCut").forced_arrow)
	return ids

func apply_assignments(scene,ids):
	var cursor=0
	if ids.size()!=assignments(scene).size():
		return
	for group in assignment_groups(scene):
		for key in (group.keys() if group is Dictionary else range(group.size())):
			group[key]=players[int(ids[cursor])]
			cursor+=1
	if phase==0 and ids.back()<=3:
		scene.find_child("LimitCut").forced_arrow=int(ids.back())
