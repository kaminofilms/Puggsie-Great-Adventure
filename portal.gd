extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	assert(g.intro and not g.voice.playing and g.anim.current_animation=="walk")
	for i in 1890:
		g._process(1./60.)
		if i==200:assert(not g.guide.visible and g.hero.position.x> -68.)
		if i==375:assert(g.guide.visible and not g.voice.playing)
		if i==470:assert(g.spoken and g.anim.current_animation=="idle")
		if i==1680:assert(g.intro and not g.guide.visible and g.elapsed>g.REVEAL)
		if i%160==0:await process_frame
	assert(not g.intro and not g.guide.visible)
	for i in [1,2,0]:
		g.hero.position=g.ground(0,0)
		g._process(.03)
		assert(not g.field.visible and not g.beyond)
		g.hero.position=g.points[i]
		g.wound(g.foes[i],10000)
		g._process(.03)
		print("Boss ",i," seals ",g.count)
	assert(g.count==3 and g.field.visible)
	g.hero.position=g.ground(0,0)
	g._process(.03)
	assert(g.beyond)
	g.toggle_atlas()
	await process_frame
	g.toggle_atlas()
	for d in g.ISLES:
		for j in range(4,40):assert(g.island(d.normalized()*j))
		g.hero.position=g.ground(600+d.x,d.y)
		g._process(.03)
	assert(g.found==3)
	g.hero.position=g.ground(600,0)
	g._process(.03)
	assert(not g.beyond and g.count==3)
	print("Intro, seals, gate, stars and return OK")
	g.bgm.stop()
	await create_timer(.25).timeout
	quit()
