extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.finish_intro()
	g.set_process(false)
	g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	g.hud.size=Vector2(1536,695)
	for i in 3:
		var e=g.foes[i]
		g.hp=5
		g.hurt=0.
		g.hero.position=g.points[i]+Vector3.BACK.rotated(Vector3.UP,g.ANGLES[i])*e.reach
		g.yaw=g.ANGLES[i]
		for j in 300:
			g._process(1./60)
			if e.state=="windup" and e.time<.2:await process_frame
			if e.state=="recover":break
		print(i," first hit ",g.hp)
		assert(g.hp==4)
		g.wound(e,ceili(e.total*.5))
		for j in 240:
			g._process(1./60)
			if e.state=="windup" and e.time<.30:g.jump()
			if e.rage and e.state=="recover":break
		print("rage ",e.rage," heavy ",e.heavy," jump ",g.hp," ",e.state)
		assert(e.rage and e.heavy and e.state=="recover" and g.hp==4)
		g.hero.position=g.ground(0,0)
		for j in 90:g._process(1./60)
	g.bgm.stop()
	await create_timer(.25).timeout
	quit()
