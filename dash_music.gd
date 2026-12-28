extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.finish_intro()
	g.set_process(false)
	g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	g.hud.size=Vector2(1536,695)
	assert(g.bgm.stream.loop and g.bgm.stream.get_length()>56.)
	var initial=g.muted
	for i in 2:
		var t=InputEventScreenTouch.new()
		t.index=4
		t.pressed=true
		t.position=Vector2(1330,277)
		g._input(t)
		var pref=ConfigFile.new()
		assert(pref.load("user://music.cfg")==OK)
		assert(g.muted==pref.get_value("audio","muted") and g.bgm.stream_paused==g.muted)
		assert(g.muted!=initial if i==0 else g.muted==initial)
		await process_frame
	print("loop and mute passed")
	var old=g.quality
	for q in 4:
		g.set_quality(q)
		g.energy=3.
		g.action(2)
		for j in 11:g._process(1./60.)
		var live=g.echoes.filter(func(e):return e.node.visible)
		print(q," afterimages ",live.size())
		assert(live.size()==3)
		for j in 30:g._process(1./60.)
		assert(g.echoes.all(func(e):return not e.node.visible))
	g.set_quality(old)
	g.bgm.stop()
	await create_timer(.25).timeout
	quit()
