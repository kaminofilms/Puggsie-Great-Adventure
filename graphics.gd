extends SceneTree
func _initialize():call_deferred("test")
func test():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.finish_intro()
	g.set_process(false)
	var old=g.quality
	for q in 4:
		g.set_quality(q)
		g.hero.position=g.ground(30,9)
		g._process(.016)
		assert(g.cam.current)
		assert(g.cam.environment.glow_enabled==(q>=2))
		for key in ["grass","soil","rock"]:
			assert(g.ground_mat.get_shader_parameter(key).get_width()==1024)
		assert(g.barks.size()>0)
		for bark in g.barks:assert(bark.get_shader_parameter("bark").get_width()>0)
		assert(g.reflecting_plane==(0 if q==3 else -1))
		assert(g.shafts.visible==(q>=2))
		assert(not g.cam.environment.fog_enabled)
		print("preset ",q," OK")
	assert(g.waters.size()==7)
	assert(absf(g.cam.position.y+g.mirror_cam.position.y+.6)<.001)
	g.hero.position=g.waters[1].position
	g._process(.016)
	assert(g.reflecting_plane==1)
	g.hero.position=g.ground(0,7)
	g._process(.016)
	assert(g.reflecting_plane==-1)
	g.set_quality(old)
	g.bgm.stop()
	await create_timer(.3).timeout
	quit()
