from pathlib import Path
"""Generate small online-only adapters for the v1.1 sequence scripts."""
HOOKS = {
    'LimitCut': ('p3/seq1_limit_cut', ['cast_lg']),
    'Wrath': ('p5/wrath/seq_wrath', ['randomize_positions','move_to_pos1']),
    'Death': ('p5/death/seq_death', ['randomize_positions','assign_ps2']),
    'Wyrm1': ('p6/seq_wyrm1', ['wyrm1_cast']),
    'Wyrm2': ('p6/seq_wyrm2', ['wyrm2_cast']),
    'Wings1': ('p6/seq_wings1', ['start_sub_sequence','nid_jump','wings1_cast']),
    'Wings2': ('p6/seq_wings2', ['start_sub_sequence','wings2_cast']),
    'Wroth': ('p6/seq_wroth', ['assign_debuffs','snapshot_am_pos']),
    'ExaflareSeq': ('p7/sequences/exaflares',['start_exaflare']),
}
CUSTOM = {'Wyrm1':'first','Wyrm2':'second','Wroth':'flames'}
def adapters():
    yield 'death_anchor', Path(__file__).with_name('death_anchor.gd').read_text()
    for key,(src,methods) in HOOKS.items():
        code = '''
func net_seed(event: String) -> void:
    seed(get_node("/root/DragonTW/Room").round_id + event.hash())
'''
        for method in methods:
            code += f'''
func {method}() -> void:
    net_seed("{key}/{method}")
    super()
'''
        if key == 'LimitCut':
            code += '''
func assign_arrows() -> void:
    net_seed("arrows")
    for group in party:
        has_arrows[group] = group == lc_key_str[forced_arrow] or randi() % 2 == 0
        if has_arrows[group] and group != lc_key_str[forced_arrow]:
            var roles = party[group].values()
            roles.sort_custom(func(a,b): return a.get_role() < b.get_role())
            roles.shuffle()
            for slot in party[group]:
                party[group][slot] = roles.pop_back()
    set_arrow_debuffs()
'''
        if key in ('Wyrm1','Wyrm2'):
            code += f'''
func assign_tethers() -> void:
    net_seed("{key}/links")
    var pool = party.values().slice(2,8)
    pool.shuffle()
    for i in 3:
        party_tether["ice%d"%i] = pool[i]
        party_tether["fire%d"%i] = pool[i+3]
'''
        if key=='Wyrm2':
            code += '''
    ice_keys.clear()
    fire_keys.clear()
    position_keys.clear()
    for i in 3:
        ice_keys.append(party.find_key(pool[i]))
        fire_keys.append(party.find_key(pool[i+3]))
    westhog = randi()%2 == 0
    for boss in ["nid","hra"]:
        var side = "w" if (boss=="nid")==westhog else "e"
        npc_db_pos[boss] = npc_positions.db["n"+side]
        npc_db_pos[boss+"_tar"] = npc_positions.db["s"+side]
'''
        if key == 'Death':
            yield 'net_Death', 'extends "res://tw/death_anchor.gd"\n'+code
            continue
        yield 'net_'+key, f'extends "res://scenes/dsr/{src}.gd"\n'+code
        if key in CUSTOM:
            yield 'net_'+key+'_tw', f'extends "res://tw/{CUSTOM[key]}.gd"\n'+code
