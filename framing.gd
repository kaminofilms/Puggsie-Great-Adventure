extends SceneTree
func _initialize():call_deferred("run")
func run():
	root.size=Vector2i(1280,720)
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var low=100.
	var right=0.
	for i in 1853:
		g._process(1./60.)
		var c=g.cam
		var t=g.elapsed
		var pos=c.position
		var floor_y=g.height(pos.x,pos.z)
		low=minf(low,pos.y-floor_y)
		assert(pos.y>floor_y+.55 and c.basis.y.y>.85)
		var aim=g.hero.position+Vector3.UP*1.45
		if t>=19.5 and t<23.5:aim=Vector3(0,8,0)
		for j in 16:
			var q=pos.lerp(aim,j/16.)
			assert(q.y>g.height(q.x,q.z)+.38)
		var screen_pos=c.unproject_position(aim)/root.get_visible_rect().size
		assert(screen_pos.x>.08 and screen_pos.x<.92, str([t,screen_pos,root.get_visible_rect().size]))
		if t>g.REVEAL:
			right=maxf(right,screen_pos.x)
			assert(screen_pos.x<.44)
		if i%50==0:await process_frame
	print("1853 frames, minimum clearance ",low," title hero x max ",right)
	g.bgm.stop()
	g.voice.stop()
	await create_timer(.25).timeout
	quit()
