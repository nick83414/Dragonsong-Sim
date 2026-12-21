extends SceneTree
func _initialize(): call_deferred("check")
func check():
 root.get_node("Global").encounter=1
 for path in ["p5/death/p5_death_main","p5/wrath/p5_wrath_main"]:
  change_scene_to_file("res://scenes/dsr/"+path+".tscn")
  await scene_changed
  await process_frame
  var n=current_scene.get_node("EncounterController").get_child(0)
  var tw=root.get_node("DragonTW")
  var menu=current_scene.find_child("P5Practice",true,false)
  var pc=current_scene.get_node("Characters/Player")
  assert(menu.selected==0)
  var wrath="wrath" in path
  if wrath:
   assert(current_scene.find_child("P5Post",true,false).selected==0)
   for first in 6:
    for last in 5:
     if not tw.valid_wrath(first,last):continue
     for iteration in 40:
      tw.assign_wrath(n.party,pc,first,last)
      assert(n.party.pre.find_key(pc).begins_with(tw.WRATH_PRE[first]))
      assert(n.party.post.find_key(pc).begins_with(tw.WRATH_POST[last]))
      assert(not n.party.pre.find_key(n.party.post.ap).begins_with("free"))
      assert(n.party.pre.find_key(n.party.post.lh).begins_with("free"))
      for p in n.party.pre.values():assert(n.party.post.values().count(p)==1)
  for i in range(1,menu.item_count):
   menu.item_selected.emit(i)
   await scene_changed
   await process_frame
   menu=current_scene.find_child("P5Practice",true,false)
   n=current_scene.get_node("EncounterController").get_child(0)
   pc=current_scene.get_node("Characters/Player")
   assert(menu.selected==i)
   if wrath:
    var part=n.party.pre
    assert(part.find_key(pc).begins_with(tw.WRATH_PRE[i]))
    var post=current_scene.find_child("P5Post",true,false)
    assert(post.is_item_disabled(2)==(i==5))
    assert(post.is_item_disabled(3)==(i!=5))
    if i==5: assert(post.selected==0)
    post.item_selected.emit(3 if i==5 else 2)
    await scene_changed
    await process_frame
    menu=current_scene.find_child("P5Practice",true,false)
    n=current_scene.get_node("EncounterController").get_child(0)
    pc=current_scene.get_node("Characters/Player")
    assert(menu.selected==i and n.party.post.find_key(pc)==("lh" if i==5 else "ap"))
   else:
    assert(n.party_doom.find_key(pc).begins_with("doom" if i==1 else "free"))
    for p in n.party.values():
     assert(n.party_doom.values().count(p)==1)
     assert((p in n.no_dooms)==n.party_doom.find_key(p).begins_with("free"))
   print("OK ",menu.text)
 print("PASS")
 quit()
