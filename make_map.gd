extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://game.tscn").instantiate()
	root.add_child(g)
	g.finish_intro()
	var img=Image.create(1024,1024,false,Image.FORMAT_RGB8)
	for j in 1024:
		var z=(j-512)/3.2
		for i in 1024:
			var x=(i-512)/3.2
			var h=g.height(x,z)
			var c=Color("1c6670").lerp(Color("68c7ad"),smoothstep(-4.,-.1,h))
			if h>-.1:
				c=Color("42834f").lerp(Color("8ab760"),smoothstep(.2,5.,h))
				c=c.lerp(Color("0e594d"),smoothstep(20.,70.,x)*.8)
				if h>10:c=c.lerp(Color("949596"),smoothstep(10.,32.,h))
				if h>35:c=c.lerp(Color("eef6f6"),smoothstep(35.,46.,h))
				if h<.39:c=Color("eed696")
				elif minf(absf(x),absf(z))<3.3:c=Color("efce82")
				elif fposmod(h,.8)<.045:c=c.darkened(.09)
			elif h>-.22:c=Color("b6f7da")
			c=c*(.98+.04*sin(x*.75+z*.3)+.024*cos(z*2.1)+randf_range(-.029,.029))
			img.set_pixel(i,j,c)
	for tree in g.trees:
		var p=tree[0]
		var x=int(512+3.2*p.x)
		var y=int(512+3.2*p.z)
		var r=int(tree[2]*6)
		for j in range(-r,r+4):
			for i in range(-r,r+1):
				var d=Vector2(i,j).length()
				if d>r:
					if Vector2(i,j-3).length()<=r:img.set_pixel(x+i,y+j,img.get_pixel(x+i,y+j).darkened(.3))
					continue
				var a=atan2(j,i)
				var c=Color("14483b").lerp(Color("61a45a"),clampf(.65-.33*(i+j)/r+.09*cos(a*7)-.36*d/r,0.,1.))
				if d>r-1:c=Color("154738")
				img.set_pixel(x+i,y+j,c)
	for i in 3:
		var start=Vector2(512,512)+Vector2(g.points[i].x,g.points[i].z)*3.2
		var tint=Color(["ad3023","ce7e19","09877b"][i])
		for k in 3:
			var s=99-21*k
			var rect=Rect2i(Vector2i(start)-Vector2i(s,s),Vector2i(s*2,s*2))
			img.fill_rect(rect.grow(3),Color("513629"))
			img.fill_rect(rect.grow(1),Color("ffd47b"))
			img.fill_rect(rect.grow(-3),tint.darkened(k*.22))
			for j in 4:
				var v=Vector2(1,1).rotated(PI*.5*j)*s
				img.fill_rect(Rect2i(Vector2i(start+v)-Vector2i(5,5),Vector2i(10,10)),Color("ffe8ae"))
		for j in 4:
			var q=start+Vector2.DOWN.rotated(-g.ANGLES[i])*(106+j*29)
			var sz=Vector2i(62,10) if i!=2 else Vector2i(10,62)
			img.fill_rect(Rect2i(Vector2i(q)-sz/2,sz),Color("482d21"))
			img.fill_rect(Rect2i(Vector2i(q)-sz/2,sz).grow(-2),Color("ffc773"))
	img.save_png("res://vale.png")
	g.bgm.stop()
	await create_timer(.25).timeout
	quit()
