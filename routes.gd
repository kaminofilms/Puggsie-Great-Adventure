extends SceneTree
func _initialize():call_deferred("test")
func test():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.finish_intro()
	g.set_process(false)
	for i in 3:
		g.hero.position=g.ground(0,0)
		g.yaw=g.ANGLES[i]
		g.stick=Vector2.UP
		for j in 1185:
			g._process(1./60.)
		print(g.names[i]," ",g.hero.position," remaining distance ",g.hero.position.distance_to(g.points[i]))
		assert(g.active_guard!=null and g.active_guard.site==i and g.hero.position.distance_to(g.points[i])<22)
		for side in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD]:
			var q=g.points[i]+side.rotated(Vector3.UP,g.yaw)*31
			assert(g.wall_stop(g.points[i],q)!=q)
	g.bgm.stop()
	await create_timer(.25).timeout
	quit()
