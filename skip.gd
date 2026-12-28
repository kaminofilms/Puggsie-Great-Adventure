extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	for i in 500:g._process(1./60.)
	assert(g.voice.playing)
	var tap=InputEventScreenTouch.new()
	tap.pressed=true
	g._input(tap)
	assert(not g.intro and not g.voice.playing and not g.guide.visible)
	assert(g.hero.position.distance_to(g.ground(-63.628,0))<.01 and g.bgm.volume_db==-12)
	g._process(.016)
	print("Tap skip OK")
	g.bgm.stop()
	await create_timer(.25).timeout
	quit()
