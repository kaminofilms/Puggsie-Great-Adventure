extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.finish_intro()
	g.set_process(false)
	for key in ["grass","soil","rock"]:
		var t=g.ground_mat.get_shader_parameter(key)
		print(key," ",t.resource_path," ",t.get_size())
		assert(t.get_width()==1024)
	assert(not g.cam.environment.fog_enabled)
	for key in ["pillar0","pillar1","pillar2","roof","tile0","tile1","tile2"]:
		var c=g.batches[g.pieces[key]][0][1].linear_to_srgb()
		print(key," ",c.to_html(false))
		if key.begins_with("pillar"):assert(c.r>c.g*3)
		if key=="roof":assert(c.b>c.r and c.r>c.g)
	var plants=0
	for geo in g.batches:
		if geo is QuadMesh:plants+=g.batches[geo].size()
	print("Flower patches ",plants," canopy meshes ",g.batches[g.canopy].size())
	assert(plants>500 and g.batches[g.canopy].size()>500)
	g.bgm.stop()
	await create_timer(.25).timeout
	quit()
