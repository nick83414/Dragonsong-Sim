extends CanvasLayer

const JOB = ["MT","ST","H1","H2","D1","D2","D3","D4"]
const TYPES = ["P2  聖杖・隕石","P4  龍眼"]
const BLUE = Color("65cdfd")
const GOLD = Color("ffcf75")
const RED = Color("ff7878")
const GREEN = Color("61efba")
var hint: CheckButton
var steps = []
var agents = []
var idx = -1
var time = 0.0
var failures = []
var guard = false
const ANGLES = [180,150,120]
var angle_menu: OptionButton

func add_angles(parent):
	angle_menu = OptionButton.new()
	parent.add_child(angle_menu)
	for degrees in ANGLES:
		angle_menu.add_item("起始塔夾角　%d°"%degrees)
	angle_menu.add_item("起始塔夾角　隨機")
	place_menu(angle_menu,2)

# Match the original sequence selector at the 1600-wide design resolution.
const MENU_SIZE = Vector2(191,32)
static func place_menu(menu: OptionButton,row: int):
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.fit_to_longest_item = false
	menu.add_theme_font_size_override("font_size",15)
	menu.custom_minimum_size = MENU_SIZE
	menu.offset_left = -236
	menu.offset_right = -45
	menu.offset_top = 21+43*row
	menu.offset_bottom = menu.offset_top+MENU_SIZE.y
	menu.focus_mode = Control.FOCUS_NONE

var rng = RandomNumberGenerator.new()
func at(octant,radius):
	return Vector2.UP.rotated(octant * PI / 4) * radius

func ring(radius):
	var a = []
	for i in 8:
		a.append(at(i,radius))
	return a

func add(title,info,spots,seconds,extra = {}):
	var s = {"title":title,"info":info,"spots":spots.duplicate(),"duration":float(seconds)}
	s.merge(extra)
	steps.append(s)

func sample(pool,count):
	var a = pool.duplicate()
	var result = []
	for i in count:
		result.append(a.pop_at(rng.randi_range(0,a.size()-1)))
	return result

func names(ids):
	var a = []
	for i in ids:
		a.append(JOB[i])
	return "、".join(a)

const ARENA_RADIUS = 375.0
const METEOR_INTERVAL = 1.426
const START_OFFSET = 5.5/45.0
const METEOR_RADIUS = 2.5*375.0/21.0
var meteor_overlap = false
var last_field = ""
var leaving_ice = false
var warning_kind = 0
var warning_roles = 0

func warning_message(kind,mask):
	var roles = range(8).filter(func(i):return mask & (1<<i))
	var reason = ["","第一輪漏踩塔","第二輪漏踩塔","隕石距離過近"][kind]
	return "【%s】%s"%[names(roles),reason]

func check_towers(s):
	var empty = false
	var covered = 0
	var extras = 0
	for owner in 8:
		var inside = players_in_circle(s.towers[owner],SOAK_RADIUS)
		if inside.is_empty():
			empty = true
		for role in inside:
			covered |= 1<<role
			if inside.size()>1 and role!=owner:
				extras |= 1<<role
	if empty:
		warning_kind = 1 if s.has("ice") else 2
		warning_roles = (255 ^ covered) | extras

const FIRE = Color("ff782e")
const UNIT = 375.0/21.0
const SOAK_RADIUS = 50.0
const TOWER_RADIUS = ARENA_RADIUS-SOAK_RADIUS
const INNER_TOWER = 112.0
# A fire center on the diagonal is equidistant from the inner tower
# and either adjacent outer tower (15 degrees off the diagonal).
const FIRE_CENTER = (TOWER_RADIUS*TOWER_RADIUS-INNER_TOWER*INNER_TOWER)/(2.0*(TOWER_RADIUS*cos(PI/12.0)-INNER_TOWER))
const FIELD_RADIUS = FIRE_CENTER-INNER_TOWER
const MOON_EDGE = TOWER_RADIUS-SOAK_RADIUS
const INNER_WAIT = 80.0
const RUN_RADIUS = 366.0
const PUSH = TOWER_RADIUS-INNER_WAIT
const DIVE_RADIUS = 4*UNIT
const SPLASH_RADIUS = 6*UNIT

func field_error(s,pos,_role):
	for key in ["ice","fire"]:
		for v in s.get(key,[]):
			if pos.distance_to(v)<FIELD_RADIUS:
				return "踩進冰圈" if key=="ice" else "踩進火圈"
	return ""

# Intersect a radial ray with the actual ice/fire circles, keeping a
# small margin for the straight chords between successive waypoints.
func field_edge(s,direction):
	var radius = 282.0
	for key in ["ice","fire"]:
		var clearance = FIELD_RADIUS+9.0
		for center in s[key]:
			var side = direction.cross(center)
			if abs(side)<clearance:
				radius = maxf(radius,direction.dot(center)+sqrt(clearance*clearance-side*side))
	return direction*minf(radius,368.0)

# Offsets in 30-degree steps. Lists are sorted cardinal, CCW, CW.
# Equal offsets across the two opposite quadrants give a full half-turn.
func farthest_pair(north,south):
	var best = [north[0],south[0]]
	for n in north:
		for s in south:
			if abs(n-s)<abs(best[0]-best[1]):
				best = [n,s]
	return best

func meteor_towers(extra,choice):
	var single = [[0],[-1],[1]]
	var double = [[0,-1],[0,1],[-1,1]]
	var layouts = []
	for north in (double if 0 in extra else single):
		for south in (double if 2 in extra else single):
			var pair = farthest_pair(north,south)
			var gap = abs(pair[0]-pair[1])
			if choice==ANGLES.size() or choice==gap:
				layouts.append([north,south,pair,gap])
	return layouts[rng.randi_range(0,layouts.size()-1)]

func meteors(forced_mask=0,mode=0):
	last_field = ""
	leaving_ice = false
	meteor_overlap = false
	warning_kind = 0
	warning_roles = 0
	var side = rng.randi_range(0,1) if forced_mask==0 else (0 if forced_mask<16 else 1)
	if mode in [2,3]:
		side = mode-2
	var groups = [[0,3,1,2],[6,5,7,4]]
	var pre = ring(0)
	for direction in 4:
		for group in groups:
			pre[group[direction]] = at(direction*2,210)
	add("隕石  ·  預站","北 MT、D3　東 H2、D2\n南 ST、D4　西 H1、D1，等點名再換位。",pre,8,{"setup":true,"preview_delay":3.0})
	var m = groups[side]
	var selected = m.filter(func(slot): return (forced_mask & (1<<slot))!=0)
	selected.append_array(sample(m.filter(func(slot):return slot not in selected),2-selected.size()))
	for n in [0,2]:
		if m[n] not in selected:
			var q = 3 if m[3] in selected else 1
			var tmp = m[n]
			m[n] = m[q]
			m[q] = tmp
	var p = ring(0)
	var other = groups[1-side]
	var info = "隕石點名　"+names(selected)+"\n"+("坦補" if side==0 else "DPS")+"拿外塔，點名換到南北。"
	for i in 4:
		p[m[i]] = at(2*i,210)
		p[other[i]] = p[m[i]]
	add("隕石  ·  配對放冰",info,p,7,{"marked":selected,"swap_delay":0.8})
	# In octants, each 30 degree tower offset is two thirds of a sector.
	var offsets = [0.0,0.0,0.0,0.0]
	var choice = angle_menu.selected
	# Two double quadrants always share an offset. A 120-degree pair
	# requires both N/S quadrants to have only one outer tower.
	var eligible = [1,3] if choice==2 else range(4)
	var extra = sample(eligible,rng.randi_range(1,2))
	if choice==1 and 0 in extra and 2 in extra:
		extra[1] = 1+2*rng.randi_range(0,1)
	var layout = meteor_towers(extra,choice)
	choice = layout[3]
	var spare = {}
	for j in 2:
		var chosen = layout[2][j]
		offsets[j*2] = chosen*2.0/3
		for alt in layout[j]:
			if alt!=chosen:
				spare[j*2] = alt*2.0/3
	for i in [1,3]:
		offsets[i] = rng.randi_range(-1,0 if i in extra else 1)*2.0/3
	var inner = sample(range(4),4-extra.size())
	var remaining = []
	var ice = p.slice(0,4)
	# One role group receives four two-player stacks. All later fields
	# share the same array so the ice stays where the hits resolved.
	steps[1].ice_targets = (m if rng.randi_range(0,1)==0 else other).duplicate()
	steps[1].puddles = ice
	for i in 4:
		p[m[i]] = at(2*i+offsets[i],TOWER_RADIUS)
		if i in extra:
			var second = spare[i] if i in spare else ((-2.0/3 if rng.randi_range(0,1)==0 else 2.0/3) if offsets[i]==0 else 2.0/3)
			p[other[i]] = at(2*i+second,TOWER_RADIUS)
		elif i in inner:
			p[other[i]] = at(2*i+1,INNER_TOWER)
			inner.erase(i)
		else:
			remaining.append(i)
	# Reserve all clockwise matches before assigning leftover inner towers.
	for i in remaining:
		var nearest = inner[0]
		for j in inner:
			if posmod(j-i,4)<posmod(nearest-i,4):
				nearest = j
		p[other[i]] = at(2*nearest+1,INNER_TOWER)
		inner.erase(nearest)
	var trail = [] # Shared live impacts, reset when a new timeline is built.
	var outer = m.duplicate()
	for j in extra:
		outer.append(other[j])
	var fire = []
	for i in 4:
		fire.append(at(i*2+1,FIRE_CENTER))
	# Keep tower centers fixed while aiming for the exposed side.
	var towers = p.duplicate()
	for i in 8:
		if i not in outer:
			p[i] = p[i].normalized()*INNER_WAIT
		elif (fire+ice).any(func(v): return v.distance_to(towers[i])<FIELD_RADIUS+SOAK_RADIUS):
			p[i] = p[i].normalized()*335
	var back = START_OFFSET if ANGLES[choice]!=180 else 0.0
	# On the 120° pattern the longer runner starts forward to free the short arc.
	for i in [0,2]:
		var bias = back if ANGLES[choice]==120 and offsets[i]<0 else -back
		offsets[i] += bias
		if bias:
			p[m[i]] = at(2*i+offsets[i],354)
	add("第一輪踩塔",info+"\n南北隕石取最遠塔，等距及東西依正點、逆時針、順時針。非隕石組取第二座外塔，否則先找順時針內塔，再補剩餘內塔。",p,4.2,{"ice":ice,"towers":towers,"fire":fire})
	for opening in steps.slice(0,2):
		opening.merge({"towers":towers,"fire":fire,"moon":true,"preview":true})
	for k in 7:
		for i in 4:
			var turn = 0.0
			if i%2==0:
				var stride = (4.0+offsets[2-i]-offsets[i])/7.0
				# The longer side of 120° needs room to pause between drops.
				if ANGLES[choice]==120:
					stride = minf(stride,2.0/3.0)
				turn = offsets[i]+stride*(k+1)
			p[m[i]] = at(2*i+turn,RUN_RADIUS)
			p[other[i]] = at(2*i+1,366 if i in extra else INNER_WAIT)
		var s = {"trail":trail,"marked":selected,"drop":true,"angle":ANGLES[choice],"number":k+1}
		s.towers = ring(TOWER_RADIUS)
		s.merge({"ice":ice,"fire":fire,"outer":outer})
		if s.angle==150:
			for role in selected:
				p[role] = field_edge(s,p[role].normalized())
		if k==6:
			s.knock = outer
		add("順時針放隕石　%d / 7"%(k+1),"點名沿外圈順時針跑半圈。\n第 5 顆外側開防擊退，內塔保持踩塔距離，對準第二輪塔等擊退。",p,METEOR_INTERVAL,s)
	for i in 4:
		p[m[i]] = at(2*i+(4 if i%2==0 else 0),TOWER_RADIUS)
		p[other[i]] = at(2*i+1,TOWER_RADIUS)
	add("第二輪踩塔","隕石到對面，另兩人東西。\n非隕石組到冰坑順時針斜角。",p,3,{"towers":p.duplicate(),"trail":trail})

# Distances use the shared 375-unit arena radius. The 3D adapter converts
# all eight live actor positions into these units before each check.
const CONTACT = 17.0
const LOCKOUT = 3.0
var red_team = []
var cooldown = []
var touching = {}
var early = false
var early_contacts = []
var burst = {}
const FIRE_VULN = 10.0
var fire_vuln = [0.,0.,0.,0.,0.,0.,0.,0.]
const DIVE_CAST_SECONDS = 2.1
const DIVE_VULN = 13.0
var dive_vuln = [0.,0.,0.,0.,0.,0.,0.,0.]

func tick_vuln(delta):
	for i in 8:
		fire_vuln[i] = maxf(0.0,fire_vuln[i]-delta)
		if fire_vuln[i]<0.000001:
			fire_vuln[i] = 0.0
		dive_vuln[i] = maxf(0.0,dive_vuln[i]-delta)
		if dive_vuln[i]<0.000001:
			dive_vuln[i] = 0.0

func players_in_circle(center,radius):
	var hits = []
	for i in 8:
		if agents[i].distance_to(center)<=radius:
			hits.append(i)
	return hits

func record_orb(s,ball):
	if burst.has(ball):
		return
	var hits = players_in_circle(ball,SPLASH_RADIUS)
	burst[ball] = {"touch":players_in_circle(ball,orb_size(s)),"hits":hits,"early":s.has("hold"),"red":red_team.duplicate()}

func orb_error(s,me):
	for ball in s.get("balls",s.get("yellow",[])):
		var assigned = s.spots[me]==ball
		if not burst.has(ball):
			if assigned:
				return "未引爆黃球" if s.has("yellow") else "未引爆藍球"
			continue
		var impact = burst[ball]
		if impact.early:
			continue
		if me in impact.hits:
			if me not in impact.red:
				return "藍線受到爆炸傷害，藍眼回血"
			if not assigned:
				return "被其他球的爆炸波及"
			if s.has("yellow") and impact.hits.size()!=2:
				return "黃球需要兩人分攤"
			if s.has("balls") and impact.hits.size()!=1:
				return "藍球爆炸波及隊友"
		elif assigned:
			return "未參與黃球分攤" if s.has("yellow") else "未撞到負責的藍球"
	return ""

func resolve_dives(s,me):
	# Correct swaps keep the planned targets. If a swap fails, only
	# actual red tethers can be hit. Keep both targets distinct.
	var targets = []
	for i in s.dives:
		if i in red_team:
			targets.append(i)
	for i in red_team:
		if targets.size()==2:
			break
		if i not in targets:
			targets.append(i)
	s.dives = targets
	var error = ""
	for victim in targets:
		for role in players_in_circle(agents[victim],DIVE_RADIUS):
			if role==me:
				if dive_vuln[role]>0:
					error = "突刺易傷期間再次被幻象衝命中"
				elif role!=victim:
					error = "被隊友的幻象衝波及"
			dive_vuln[role] = DIVE_VULN
	return error


func update_lines(delta):
	var contacts = {}
	for i in 8:
		cooldown[i] = maxf(0, cooldown[i]-delta)
	for i in 8:
		for j in range(i+1,8):
			if agents[i].distance_squared_to(agents[j]) > CONTACT*CONTACT:
				continue
			var key = i*8+j
			contacts[key] = true
			if touching.has(key) or cooldown[i]>0 or cooldown[j]>0:
				continue
			if (i in red_team)==(j in red_team):
				continue
			red_team[red_team.find(i if i in red_team else j)] = j if i in red_team else i
			cooldown[i] = LOCKOUT
			cooldown[j] = LOCKOUT
	touching = contacts

func orb_size(s):
	if not s.has("hold"):
		return 32.0
	# Small, medium, then full size when the resolution step begins.
	return 14.0 if time>s.duration*0.5 else 23.0


func eyes():
	early_contacts.clear()
	burst.clear()
	dive_vuln.fill(0.0)
	fire_vuln.fill(0.0)
	red_team.clear()
	cooldown = [0.,0.,0.,0.,0.,0.,0.,0.]
	touching.clear()
	early = false
	var p = ring(0)
	for i in 8:
		p[i] = Vector2(0,85)
	add("雙龍眼  ·  靈魂增益","全隊在場中偏南集合。",p,4,{"eyes":true})
	var initial = sample(range(8),4)
	var west = Vector2(-156,0)
	var yellow = [Vector2(-300,0),Vector2(300,0)]
	# Quadrants NW, NE, SW, SE, indexed by MT, ST, H1, H2.
	var partners = [4,7,5,6]
	var balls = [Vector2(-156,-96),Vector2(156,-96),Vector2(-156,96),Vector2(156,96)]
	for i in 4:
		p[i] = Vector2(balls[i].x*0.48,balls[i].y*0.32)
		p[partners[i]] = Vector2(balls[i].x*0.48,balls[i].y)
	add("雙龍眼  ·  預站","先分散，等待連線。",p,3,{"eyes":true})
	# Correct tethers use the waiting spots immediately. Only mismatches meet.
	for i in 4:
		p[i] = yellow[i%2]*0.76 + Vector2(0,-30 if i<2 else 30)
	var opening = p.duplicate()
	for i in 8:
		if (i in initial) != (i<4):
			opening[i] = Vector2.ZERO
	add("紅藍線  ·  場中換色","紅線坦補直接到黃球前等待，藍線 DPS 留在斜角。\n顏色不符到場中央換線，換好立即離開。",opening,3.2,{"exchange":true,"eyes":true,"red":initial})
	add("黃球  ·  等待","停在球外，等黃球第二次變大。",p,2.9,{"eyes":true,"red":range(4),"yellow":yellow,"hold":true})
	for i in 4:
		p[i] = yellow[i%2]
	add("黃球  ·  第二次變大","MT、H1 西，ST、H2 東。\n坦補兩人一球，DPS 等待。",p,1.2,{"eyes":true,"red":range(4),"yellow":yellow})
	# Keep red players at the impact until a blue player reaches them.
	for i in 4:
		p[partners[i]] = p[i]
	add("黃球消失  ·  DPS 接紅線","紅線留在黃球原位，藍線過去接。\n西側 D1、D2，東側 D3、D4。",p,2.6,{"exchange":true,"eyes":true,"red":range(4)})
	for i in 4:
		p[i] += Vector2(0,-39 if i<2 else 39)
		p[partners[i]] = p[i]
		p[partners[i]] = balls[i]+(p[partners[i]]-balls[i]).normalized()*72
	add("藍球  ·  等待","停在球外，等藍球第二次變大。",p,2.2,{"eyes":true,"red":range(4,8),"balls":balls,"hold":true})
	for i in 4:
		p[partners[i]] = balls[i]
	add("藍球  ·  第二次變大","DPS 一人撞一顆，爆炸後集合西眼。",p,1.2,{"eyes":true,"red":range(4,8),"balls":balls})
	steps[2].small_yellow = yellow
	for stage in range(2,6):
		steps[stage].small_blue = balls
	var slots = [4,5,6,7]
	var first = []
	for i in 4:
		p[i] = west
		p[slots[i]] = west+at(-1-i*2,121)
	for wave in 4:
		var hits = sample(range(4),2)
		hits.sort()
		var out = [slots[hits[0]],slots[hits[1]]]
		var info = "紅線在西眼四角分散，藍線站眼上。"
		add("幻象衝  ·  第 %d 輪"%(wave+1),info,p,12.0 if wave==0 else DIVE_CAST_SECONDS,{"eyes":true,"red":slots.duplicate(),"dives":out})
		if wave==3:
			break
		var incoming = [[2,3],[0,1],first][wave]
		if wave==0:
			first = out.duplicate()
			first.sort()
		for k in 2:
			p[incoming[k]] = p[out[k]]
		add("幻象衝  ·  接線","由北逆時針依序接線\n%s → %s　　%s → %s"%[JOB[incoming[0]],JOB[out[0]],JOB[incoming[1]],JOB[out[1]]],p,3,{"exchange":true,"eyes":true,"red":slots.duplicate()})
		for k in 2:
			slots[hits[k]] = incoming[k]
			p[out[k]] = west

# Once an assigned exchange succeeds, leave the rendezvous immediately.
func exchanged(s,i):
	if not s.get("exchange",false):
		return false
	var needs_red = i in steps[idx+1].red
	return (i in s.red)!=needs_red and (i in red_team)==needs_red

func advance(delta,me):
	var s = steps[idx]
	if s.has("eyes"):
		tick_vuln(delta)
	if s.has("red"):
		if red_team.is_empty():
			red_team = s.red.duplicate()
		update_lines(delta)
	if s.has("eyes"):
		var contacts = []
		for key in ["small_yellow","small_blue","yellow","balls"]:
			var preview = key.begins_with("small_")
			if not preview and not s.has("hold"):
				continue
			for ball in s.get(key,[]):
				var radius = 14.0 if preview else orb_size(s)
				if agents[me].distance_to(ball)<=radius:
					contacts.append(ball)
					if ball not in early_contacts:
						var color = "黃球" if key.ends_with("yellow") else "藍球"
						failures.append("【%s】過早碰到%s，請等第二次變大。"%[JOB[me],color])
		early_contacts = contacts
	for ball in s.get("balls",s.get("yellow",[])):
		if s.has("hold"):
			continue
		if not burst.has(ball) and not players_in_circle(ball,orb_size(s)).is_empty():
			record_orb(s,ball)
		if burst.has(ball) and not burst[ball].has("fire_applied"):
			burst[ball].fire_applied = true
			for role in burst[ball].hits:
				if role==me and fire_vuln[role]>0:
					var orb = "黃球" if s.has("yellow") else "藍球"
					failures.append("【%s】火屬性易傷期間再次受到%s爆炸傷害"%[JOB[role],orb])
					early = true
				fire_vuln[role] = FIRE_VULN
	warning_kind = 0
	warning_roles = 0
	if s.has("fire") and s.duration-time+delta>=s.get("preview_delay",0.0):
		var hit = field_error(s,agents[me],me)
		if leaving_ice:
			leaving_ice = hit=="踩進冰圈" and time>delta
			if leaving_ice:
				hit = ""
		if not hit.is_empty() and hit!=last_field:
			failures.append("【%s】%s"%[JOB[me],hit])
		last_field = hit
	time -= delta
	if s.has("drop") and absf(time)<0.000001:
		time = 0.0
	if time>0:
		return
	var error = ""
	if s.has("ice_targets"):
		var stacks = 0
		for i in 4:
			var center = agents[s.ice_targets[i]]
			s.puddles[i] = center
			var hits = players_in_circle(center,7*UNIT)
			if me in hits:
				stacks+=1
				if hits.size()!=2:
					error = "冰圈需要兩人分攤"
		if stacks!=1:
			error = "漏接冰圈分攤" if stacks==0 else "同時吃到多組冰圈"
	var soak = s.has("towers") and not s.has("drop") and not s.has("preview")
	if soak:
		check_towers(s)
	# Tower resolution and each impact lock the following pair for one interval.
	if idx+1<steps.size() and steps[idx+1].has("drop"):
		var upcoming = steps[idx+1]
		upcoming.locked = {}
		for role in upcoming.marked:
			upcoming.locked[role] = agents[role]
	if s.has("ice_targets"):
		# A stack creates ice under its participants; allow the initial exit.
		leaving_ice = s.puddles.any(func(v):return agents[me].distance_to(v)<FIELD_RADIUS)
	if s.has("moon") and agents[me].length()>=MOON_EDGE:
		error = "踩進外圈月環"
	if s.has("dives"):
		error = resolve_dives(s,me)
	# Resolve the saved positions even if the runners have since turned or stopped.
	if s.has("drop"):
		# Appending in order also checks the two simultaneous impacts.
		for role in s.marked:
			for j in s.trail.size():
				if s.locked[role].distance_to(s.trail[j])<2*METEOR_RADIUS:
					meteor_overlap = true
					warning_kind = 3
					warning_roles |= (1<<role) | (1<<s.marked[j%2])
			s.trail.append(s.locked[role])
	if s.has("knock"):
		for i in 8:
			if i!=me and i not in s.knock:
				agents[i] += agents[i].normalized()*PUSH
		if (me in s.knock) != guard:
			error = "外側未防擊退" if me in s.knock else "內側應接擊退"
		if not guard:
			agents[me] += agents[me].normalized()*PUSH
			agents[me] = agents[me].limit_length(370)
	if error.is_empty() and s.has("red") and idx+1<steps.size() and (me in red_team)!=(me in steps[idx+1].red):
		error = "連線顏色錯誤，請與異色隊友接觸"
	if (s.has("yellow") or s.has("balls")) and not s.has("hold"):
		var mistake = orb_error(s,me)
		if not mistake.is_empty():
			error = mistake
	if not early and not error.is_empty() and not s.has("setup"):
		failures.append("【%s】%s"%[JOB[me],error])
	early = false
	idx += 1
	guard = false
	if idx < steps.size():
		# Carry sub-frame overshoot between impacts so seven intervals total 9.982 s.
		var remainder = minf(time,0.0) if s.has("drop") and steps[idx].has("drop") else 0.0
		time = steps[idx].duration + remainder
		if steps[idx].has("hold"):
			burst.clear()
		if steps[idx].has("red") and red_team.is_empty():
			red_team = steps[idx].red.duplicate()

