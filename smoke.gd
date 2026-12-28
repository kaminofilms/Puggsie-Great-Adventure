extends SceneTree
var g
func touch(i,p,on=true):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=p
	e.pressed=on
	g._input(e)
func drag(i,p):
	var e=InputEventScreenDrag.new()
	e.index=i
	e.position=p
	g._input(e)
func step(n):
	for i in n:g._process(1./60.)
func _initialize():call_deferred("run")
func run():
	g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.finish_intro()
	g.set_process(false)
	g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	g.hud.size=Vector2(1536,695)
	step(1)
	assert(g.hero.position.distance_to(g.ground(-63.628,0))<.01 and g.count==0 and not g.field.visible)
	assert(g.foes.size()==3 and g.active_guard==null)
	print("Zone 4 start ",g.hero.position," gate locked")
	for key in ["wind","impact","water","hero","ground","ink","bark"]:
		print(key,load("res://"+key+".gdshader").get_shader_uniform_list().size())
	touch(2,Vector2(1410,126))
	assert(g.atlas_open)
	var before=g.clock
	step(10)
	assert(g.clock==before)
	await process_frame
	touch(2,Vector2(700,350))
	assert(not g.atlas_open)
	for i in 4:
		touch(3,Vector2(1410,277))
		step(3)
		print("Quality ",g.quality)
	g.set_quality(3)
	touch(0,Vector2(1412,479))
	step(30)
	var z=g.hero.position.z
	step(60)
	print("hold ",z-g.hero.position.z," ",g.anim.current_animation)
	touch(1,Vector2(160,490))
	touch(2,Vector2(520,250))
	touch(3,Vector2(720,250))
	drag(3,Vector2(900,250))
	step(30)
	print("zoom ",g.zoom," stick ",g.stick," sprint ",g.runner)
	for i in 4:touch(i,Vector2.ZERO,false)
	g.energy=3
	g.action(3)
	step(28)
	print("Lotus ",g.flash.visible,g.screen.visible)
	step(50)
	g.jump()
	step(60)
	g.clock=240.
	step(10)
	print("night ",g.sun.light_energy)
	print("echoes ",g.echoes.size())
	g.set_quality(1)
	for j in [2,0,1]:
		g.hero.position=g.points[j]
		for i in 900:
			if i%15==0:g.strike()
			step(1)
			if not g.beams[j].visible:break
		print("cleared ",g.count," hp ",g.hp)
	g.bgm.stop()
	await create_timer(.25).timeout
	quit(0 if g.count==3 and g.field.visible else 1)
