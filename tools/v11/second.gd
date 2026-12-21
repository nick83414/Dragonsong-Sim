extends "res://scenes/dsr/p6/seq_wyrm2.gd"


func _ready() -> void:
	super()
	if wb2_index == 0:
		pc_positions.pre_pos.merge({"r1":Vector2(0,40), "h1":Vector2(-3,-27)}, true)
	var original: Vector2 = pc_positions.vow5.r1
	pc_positions.vow5.r1 = pc_positions.vow5.r2
	pc_positions.vow5.r2 = original


func move_to_wyrm_pos() -> void:
	if wb2_index != 0:
		super()
		return
	if orb_config != 2:
		for tank in ["t1","t2"]:
			party[tank].move_to(pc_positions.wyrm2[tank])
	pc_positions.wyrm2.south = Vector2([-6,6,0][orb_config],40)
	position_keys = preload("res://tw/tuufless.gd").second_breath(ice_keys)
	move_to_tether_positions()


func move_to_vow_5() -> void:
	super()
	melee_vow_target.move_to(pc_positions.vow5.r1)


func vow_hit_5() -> void:
	var hit = ground_aoe_controller.spawn_circle(v2(melee_vow_target.global_position),
		VOW_RADIUS, 0.3, Color.WEB_PURPLE, [2,2,"滅殺的誓言（傳毒）",[melee_vow_target, party.r1]])
	var targets: Array = await hit.get_collisions()
	for pc in targets:
		if pc != melee_vow_target:
			pc.add_debuff(vow_icon_scene, 34.0)
	melee_vow_target.add_debuff(atonement_icon_scene, ATONEMENT_DURATION)
